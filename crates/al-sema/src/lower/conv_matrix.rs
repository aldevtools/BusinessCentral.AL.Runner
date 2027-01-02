//! The cells of the run matrix of implicit conversions (`al_builtins::conv`) seen from the lowering: which pairs of types
//! a conversion the matrix pins joins.
//!
//! The run matrix cells (`al_builtins::conv`) in the lowering: the false branch of `?:` converts to

use crate::types::Ty;
use al_builtins::conv::{Family, Kind, verdict};

/// The builtins whose text argument the probe of assumption `variant-no-text-into-text` measured from a Variant variable.
const TEXT_ARGUMENT: [&str; 5] = [
    "TextBuilder.Append#1",
    "Text.StrLen#1",
    "Text.UpperCase#1",
    "Text.CopyStr#1",
    "Text.StrPos#1",
];

/// The kind of the matrix a type is, `None` for a type the matrix does not try.
pub(super) fn kind(ty: &Ty) -> Option<Kind> {
    Some(match ty {
        Ty::Integer => Kind::Integer,
        Ty::BigInteger => Kind::BigInteger,
        Ty::Decimal => Kind::Decimal,
        Ty::Char => Kind::Char,
        Ty::Byte => Kind::Byte,
        Ty::Option(_) => Kind::Option,
        Ty::Enum(_) => Kind::Enum,
        Ty::Text(_) => Kind::Text,
        Ty::Code(_) => Kind::Code,
        Ty::Label => Kind::Label,
        Ty::Guid => Kind::Guid,
        Ty::Duration => Kind::Duration,
        Ty::Boolean => Kind::Boolean,
        Ty::Date => Kind::Date,
        Ty::Time => Kind::Time,
        Ty::DateTime => Kind::DateTime,
        Ty::Variant => Kind::Variant,
        _ => return None,
    })
}

/// Whether the matrix holds the cell (`a`, `b`) of `family`.
pub(super) fn covers(family: Family, a: &Ty, b: &Ty) -> bool {
    matches!((kind(a), kind(b)), (Some(a), Some(b)) if verdict(family, a, b).is_some())
}

impl super::Lowerer<'_> {
    /// An element of `in [...]` or a case label `n` (of `family`, `CmpIn` or `CmpCase`) whose type differs from the selector's
    /// `sel` and whose pair the matrix holds: the element converts to the selector's type before the comparison
    /// (corpus:"LT Y31 Cmp Integer"/Integer_Decimal: `Integer_Decimal` 1 in [1.5] raises ConversionCast to Int32,
    /// `Code10_Text` 'ABC' in ['abc'] is true, `Text10_Text` a 36-character element raises StringLengthExceeded, `Text_Guid`
    /// 'a' in [Guid] is false). The matrix tries variables only: a literal or a range keeps the plain comparison (`None`).
    pub(super) fn matrix_set_elem(
        &mut self,
        family: Family,
        sel: &Ty,
        n: &al_syntax::SyntaxNode,
    ) -> super::L<Option<al_ir::SetElem>> {
        use al_syntax::SyntaxKind;
        if matches!(n.kind(), SyntaxKind::RangeExpr | SyntaxKind::Literal) {
            return Ok(None);
        }
        let ty = self.ty_of(n);
        if &ty == sel || !covers(family, sel, &ty) {
            return Ok(None);
        }
        let e = self.expr(n)?;
        Ok(Some(al_ir::SetElem::One(self.convert_to(sel, &ty, e)?)))
    }
}

impl super::Lowerer<'_> {
    /// Whether `yes ? ... : no` hands the Variant a TextConstant when the Label branch is taken: a Label before the colon against
    /// another Label or against a Text or Code that is no literal (types/Y81LabelVariant.al routes 1, 4, 6, 8, 10 and 13
    /// give IsTextConstant for the Label branch; routes 2, 3, 5, 7, 9, 11 and 12, with a literal or the Label second, give Text or
    /// Code; needs corpus bump).
    fn label_branch_is_text_constant(&self, yes: &al_syntax::SyntaxNode, no: &al_syntax::SyntaxNode) -> bool {
        let literal = no.kind() == al_syntax::SyntaxKind::Literal
            && al_syntax::ast::significant_green_tokens(no).any(|t| t.kind() == al_syntax::SyntaxKind::StringLit);
        matches!(self.ty_of(yes), Ty::Label)
            && match self.ty_of(no) {
                Ty::Label => true,
                Ty::Text(_) | Ty::Code(_) => !literal,
                _ => false,
            }
    }

    /// `node` lowered for a slot of type `target`: a conditional with a Label branch that gives a Variant a TextConstant is built
    /// branch by branch (the Label branch is a TextConstant, the other branch a Variant of its own kind), anything else as `expr`.
    pub(super) fn expr_into(&mut self, target: &Ty, node: &al_syntax::SyntaxNode) -> super::L<al_ir::Expr> {
        let mut inner = node.clone();
        while inner.kind() == al_syntax::SyntaxKind::ParenExpr {
            match inner.children().next() {
                Some(next) => inner = next,
                None => break,
            }
        }
        let kids: Vec<al_syntax::SyntaxNode> = inner.children().collect();
        if !matches!(target, Ty::Variant) || inner.kind() != al_syntax::SyntaxKind::TernaryExpr || kids.len() != 3 {
            return self.expr(node);
        }
        if !self.label_branch_is_text_constant(&kids[1], &kids[2]) {
            return self.expr(node);
        }
        let cond = self.expr(&kids[0])?;
        let yes = self.expr(&kids[1])?;
        let yes = al_ir::Expr::Builtin {
            id: super::call::builtin_id("Variant.FromTextConstant#1")?,
            receiver: None,
            args: vec![al_ir::Arg::Value(yes)],
            ret_used: true,
        };
        let no_ty = self.ty_of(&kids[2]);
        let no = self.expr(&kids[2])?;
        let no = if matches!(no_ty, Ty::Label) {
            al_ir::Expr::Builtin {
                id: super::call::builtin_id("Variant.FromTextConstant#1")?,
                receiver: None,
                args: vec![al_ir::Arg::Value(no)],
                ret_used: true,
            }
        } else {
            self.convert_to(&Ty::Variant, &no_ty, no)?
        };
        Ok(al_ir::Expr::Ternary(Box::new(cond), Box::new(yes), Box::new(no)))
    }

    /// `V := B ? x : y` into a Variant with a Label branch and one of another type: in BC the Variant holds the branch taken
    /// with its own type, a Label answering no Is... test and a Code staying a Code (types/operators-expressions/
    /// corpus:"LT Y31 Cd Label"/Label_Text, corpus:"LT Y31 Cd Label"/Label_Code10, LT Y31 Cd Label `Label_Text`, `Label_Code10`: `|abc` and `Code|A`). That Variant kind is not built
    /// (a plain Label goes in as a TextConstant only where `text_constant_into_variant` says), so the shape is refused.
    pub(super) fn refuse_label_ternary_into_variant(
        &mut self,
        target: &Ty,
        rhs: &al_syntax::SyntaxNode,
    ) -> super::L<()> {
        if !matches!(target, Ty::Variant) || rhs.kind() != al_syntax::SyntaxKind::TernaryExpr {
            return Ok(());
        }
        let kids: Vec<al_syntax::SyntaxNode> = rhs.children().collect();
        let (Some(yes), Some(no)) = (kids.get(1), kids.get(2)) else {
            return Ok(());
        };
        let (t, f) = (self.ty_of(yes), self.ty_of(no));
        // A Guid against a Label is pinned into a Variant (corpus:"LT UF Tern Guid Label").
        let guid = matches!(t, Ty::Guid) || matches!(f, Ty::Guid) || self.label_branch_is_text_constant(yes, no)
            // A Label against a text literal is a Text whichever branch is taken (Y81LabelVariant.al routes 2 and 12).
            || (matches!(t, Ty::Label) && matches!(f, Ty::Text(_) | Ty::Code(_)));
        // A Label false branch after a Text or Code true branch takes the true branch's type: `Text|abc` and `Code|ABC`
        // (corpus:"LT Y31 Cd Text10"/Text10_Label, corpus:"LT Y31 Cd Code10"/Code10_Label).
        let label_takes_text = matches!(f, Ty::Label) && matches!(t, Ty::Text(_) | Ty::Code(_));
        // Two Labels hold a TextConstant in BC (corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_14, corpus:"LT Y66 Ternary Label"/Pair14, corpus:"LT Y66 Ternary Label"/Pair14Variant, corpus:"LT Y66 Ternary Label"/Pair14Into, corpus:"LT Y66 Ternary Label"/Y66_Ternary_Pair_15, corpus:"LT Y66 Ternary Label"/Pair15, corpus:"LT Y66 Ternary Label"/Pair15Variant, corpus:"LT Y66 Ternary Label"/Pair15Into, `LblMax : Lbl` and
        // `Lbl : LblMax`, real BC values not on corpus master yet), which is not built either.
        let two_labels = false;
        if (t != f || two_labels) && !guid && !label_takes_text && (matches!(t, Ty::Label) || matches!(f, Ty::Label)) {
            return Err(format!(
                "a conditional expression with a Label branch ({t} and {f}) into a Variant: the Variant holds a Label kind that is not built"
            ));
        }
        Ok(())
    }
}

impl super::Lowerer<'_> {
    /// The shapes refused for an argument handed to a Variant parameter; `Ok(Some(held))` when the argument goes in as a
    /// TextConstant (`text_constant_into_variant`).
    pub(super) fn refuse_variant_argument(
        &self,
        target: &Ty,
        node: &al_syntax::SyntaxNode,
        site: super::held_text::TextConstantSite,
    ) -> super::L<Option<super::held_text::HeldText>> {
        self.refuse_session_ending_ternary(target, node)?;
        self.text_constant_into_variant(target, node, site)
    }

    /// `Cond ? Label : 'literal'` (a Label before the colon, a text literal after it) as the exit value of a Variant function
    /// or as the argument of a Variant parameter: BC 29 ends the whole session when the codeunit holding it is loaded, even if
    /// the routine is never called (writer Y81, types/Y81LabelVariant.al codeunit 94259 "LT Y81 Label Variant
    /// Held", Suspect_ReturnLabelOrLiteral and Suspect_ArgumentLabelOrLiteral; needs corpus bump). The literal-first order,
    /// two Labels, an assignment and a named return value do not crash and are not refused here.
    pub(super) fn refuse_session_ending_ternary(&self, target: &Ty, node: &al_syntax::SyntaxNode) -> super::L<()> {
        let mut node = node.clone();
        while node.kind() == al_syntax::SyntaxKind::ParenExpr {
            match node.children().next() {
                Some(inner) => node = inner,
                None => break,
            }
        }
        if !matches!(target, Ty::Variant) || node.kind() != al_syntax::SyntaxKind::TernaryExpr {
            return Ok(());
        }
        let kids: Vec<al_syntax::SyntaxNode> = node.children().collect();
        let (Some(yes), Some(no)) = (kids.get(1), kids.get(2)) else {
            return Ok(());
        };
        let literal = no.kind() == al_syntax::SyntaxKind::Literal
            && al_syntax::ast::significant_green_tokens(no).any(|t| t.kind() == al_syntax::SyntaxKind::StringLit);
        if matches!(self.ty_of(yes), Ty::Label) && literal {
            return Err(
                "a conditional expression `Cond ? Label : 'literal'` as a Variant argument or the exit value of a \
                 Variant function: Business Central 29 ends the whole session when the codeunit is loaded (refused statically)"
                    .into(),
            );
        }
        Ok(())
    }
}

impl super::Lowerer<'_> {
    /// `G += T` with a Guid `G` and a Text, Code or Label `T`: the Guid stays as it was, whatever the text, a text that is no
    /// GUID included (corpus:"LT Y31 Ar Text"/Text_Guid, LT Y31 Ar Text `Text_Guid`, Text10, Code10, Label:
    /// `compound_add`). The right side is still evaluated.
    pub(super) fn guid_plus_text_is_kept(&self, target: &Ty, rhs: &al_syntax::SyntaxNode) -> bool {
        matches!(target, Ty::Guid) && covers(Family::AddAssign, &self.ty_of(rhs), target)
    }
}

impl super::Lowerer<'_> {
    /// `value`, of type Variant, wrapped in `Variant.Into#1` when it goes into a slot of a kind the matrix tries from a
    /// Variant (`al_builtins::conv::variant_into`): the cells pinned for a Variant apply to it, and to no other dynamic value.
    /// A value already wrapped (by [`Self::variant_into_assigned`]) is left as it is.
    pub(super) fn variant_into(&self, target: &Ty, value: al_ir::Expr) -> super::L<al_ir::Expr> {
        if super::convert::is_builtin(&value, "Variant.Into#1") {
            return Ok(value);
        }
        match kind(target).and_then(al_builtins::conv::kind_code) {
            Some(code) => into_call(value, code),
            None => Ok(value),
        }
    }

    /// [`Self::variant_into`] at an assignment `Target := V`: the code carries `AT_ASSIGNMENT`, so the rules measured only for
    /// `:=` apply (an unassigned Variant, the flag's text), and a RecordId, RecordRef or Record slot takes the errors pinned for
    /// a Variant (`conv::record_slot_code`; corpus:"TYP Variant RecId Conv Test", corpus:"LT VaT Convert Errors"/TextVariant_To_Record_RecordRef_Codeunit_List). An argument and
    /// `exit` are not measured for these and keep [`Self::variant_into`].
    pub(super) fn variant_into_assigned(&self, target: &Ty, value: al_ir::Expr) -> super::L<al_ir::Expr> {
        if super::convert::is_builtin(&value, "Variant.Into#1") {
            return Ok(value);
        }
        let code = kind(target).and_then(al_builtins::conv::kind_code).or_else(|| {
            self.rt(target)
                .ok()
                .as_ref()
                .and_then(al_builtins::conv::record_slot_code)
        });
        match code {
            Some(code) => into_call(value, code | al_builtins::conv::AT_ASSIGNMENT),
            None => Ok(value),
        }
    }

    /// The value of argument `i` of the builtin `id`, as `builtin_value_arg` gives it; a value that is a Variant when the code
    /// runs, passed as the fill of `PadLeft` or `PadRight`, is converted here: a `Variant` (`al_builtins::conv::AS_PAD_FILL`), and the `Value`,
    /// `GetRangeMin` or `GetRangeMax` of a FieldRef, which the checker types as Unknown (`AS_PAD_FIELD_FILL`).
    /// A record's `GetRangeMin` and `GetRangeMax` are not in that list: BC types them as the field and does not compile a
    /// Text or Code bound here (AL0133, also for a length of 1; seen in a standalone app, a corpus case cannot hold it).
    pub(super) fn pad_fill_arg(&mut self, id: &str, i: usize, a: &al_syntax::SyntaxNode) -> super::L<al_ir::Expr> {
        let value = self.builtin_value_arg(a)?;
        let fill = i == 1
            && matches!(
                id,
                "Text.PadLeft#1"
                    | "Text.PadRight#1"
                    | "Label.PadLeft#1"
                    | "Label.PadRight#1"
                    | "TextConst.PadLeft#1"
                    | "TextConst.PadRight#1"
            );
        if !fill {
            return Ok(value);
        }
        let from_field = ["FieldRef.Value#1", "FieldRef.GetRangeMin#1", "FieldRef.GetRangeMax#1"]
            .iter()
            .any(|id| super::convert::is_builtin(&value, id));
        let entry = if from_field {
            al_builtins::conv::AS_PAD_FIELD_FILL
        } else if matches!(self.ty_ref(a), Ty::Variant) {
            al_builtins::conv::AS_PAD_FILL
        } else {
            return Ok(value);
        };
        match kind(&Ty::Char).and_then(al_builtins::conv::kind_code) {
            Some(code) => into_call(value, code | entry),
            None => Ok(value),
        }
    }

    /// `value`, of type Variant, on its way into the Text or Code `target` at a place whose rules `at` names
    /// (`conv::FROM_VARIABLE`, `INTO_FIELD`, `AT_ASSIGNMENT`, `BY_VALUE_ARGUMENT`).
    pub(super) fn variant_into_text(&self, target: &Ty, value: al_ir::Expr, at: i32) -> super::L<al_ir::Expr> {
        match kind(target).and_then(al_builtins::conv::kind_code) {
            Some(code) => into_call(value, code | at),
            None => Ok(value),
        }
    }

    /// `value`, of type Variant, on its way into `target` at a place the probe of assumption `variant-no-text-into-text`
    /// measured: into a Text or Code every content that is no text raises, when the source is measured too
    /// ([`measured_source`]). Anything else goes the way of [`Self::variant_into`].
    pub(super) fn variant_into_measured(&self, target: &Ty, value: al_ir::Expr, at: i32) -> super::L<al_ir::Expr> {
        if measured_source(&value) && matches!(target, Ty::Text(_) | Ty::Code(_)) {
            self.variant_into_text(target, value, al_builtins::conv::MEASURED | at)
        } else if at == 0 {
            self.variant_into(target, value)
        } else {
            Ok(value)
        }
    }

    /// The slot of the Variant variable `a` as the first argument (`param` Text) of a builtin of [`TEXT_ARGUMENT`].
    pub(super) fn text_argument_slot(&self, id: &str, param: &str, a: &al_syntax::SyntaxNode) -> Option<Ty> {
        let variable = matches!(self.res(a), Some(super::Res::Local(_) | super::Res::Global(_)));
        (param == "Text" && TEXT_ARGUMENT.contains(&id) && variable && matches!(self.ty_ref(a), Ty::Variant))
            .then_some(Ty::Text(None))
    }

    /// The argument `a` of a List or Dictionary method (`id`) for a slot of the element, key or value type `slot`, or of a builtin
    /// of [`TEXT_ARGUMENT`]. A Variant into a Text raises as at `:=` for the methods the probe of `variant-no-text-into-text` has;
    /// others convert as before.
    pub(super) fn slot_arg(&mut self, id: &str, slot: &Ty, a: &al_syntax::SyntaxNode) -> super::L<al_ir::Expr> {
        let mut value = self.expr(a)?;
        let measured = matches!(
            id,
            "List.Add#1"
                | "List.Set#1"
                | "List.Insert#1"
                | "List.Contains#1"
                | "List.IndexOf#1"
                | "List.Remove#1"
                | "Dictionary.Add#1"
                | "Dictionary.Set#1"
                | "Dictionary.ContainsKey#1"
        ) || TEXT_ARGUMENT.contains(&id);
        if measured && matches!(slot, Ty::Text(None)) && matches!(self.ty_ref(a), Ty::Variant) {
            let at = match id {
                "TextBuilder.Append#1" => al_builtins::conv::BUILTIN_ARGUMENT | al_builtins::conv::BUILDER_APPEND,
                _ if TEXT_ARGUMENT.contains(&id) => al_builtins::conv::BUILTIN_ARGUMENT,
                _ => al_builtins::conv::BUILTIN_ARGUMENT | al_builtins::conv::COLLECTION_ARGUMENT,
            };
            value = self.variant_into_measured(slot, value, at)?;
        }
        Ok(al_ir::Expr::Convert(self.rt(slot)?, Box::new(value)))
    }

    /// `value`, of type Variant, handed to the by-value Text or Code parameter `param` of `callee` (object, routine). It goes in
    /// as it is: the callee's binding converts it, and raises TypeConversion for every content that is no text
    /// (corpus:"LT VarNum Text Param"; the text follows the session language, corpus:"LT P147 Date To Text"). The cells the
    /// matrix pins for a Variant apply first (`Variant.Into#1`: a Byte is its character). An event has no binding of its own:
    /// it raises at the call. That an Option, a Duration, a RecordId or a Record raises inside the try of a TryFunction callee
    /// (`try_result`: one whose result is used) is assumption `variant-no-text-into-text`.
    pub(super) fn variant_into_text_param(
        &self,
        param: &Ty,
        value: al_ir::Expr,
        callee: (usize, usize),
        try_result: bool,
    ) -> super::L<al_ir::Arg> {
        let value = if self.is_event_publisher(callee.0, callee.1) {
            self.variant_into_measured(param, value, 0)?
        } else {
            let try_flag = if try_result { al_builtins::conv::TRY_CALL } else { 0 };
            self.variant_into_text(
                param,
                value,
                al_builtins::conv::BY_VALUE_ARGUMENT | al_builtins::conv::MEASURED | try_flag,
            )?
        };
        Ok(al_ir::Arg::Value(value))
    }

    /// `value`, of type Variant, used as an AL condition (`if`, `while`, `until`, `not`): `Variant.Into#1` with `AS_CONDITION`
    /// answers the Boolean for the values measured as a condition and refuses the others (`conv::variant`).
    pub(super) fn variant_condition(&self, value: al_ir::Expr) -> super::L<al_ir::Expr> {
        into_call(value, al_builtins::conv::AS_CONDITION)
    }
}

/// Whether the probe of assumption `variant-no-text-into-text` has the source of the Variant `value`: a variable, an array element,
/// a call, or a conditional expression of two such sources. `FieldRef.Value` is none: it converts.
fn measured_source(value: &al_ir::Expr) -> bool {
    match value {
        al_ir::Expr::Load(_) | al_ir::Expr::Call { .. } | al_ir::Expr::InterfaceCall { .. } => true,
        al_ir::Expr::Ternary(_, yes, no) => measured_source(yes) && measured_source(no),
        _ => false,
    }
}

fn into_call(value: al_ir::Expr, code: i32) -> super::L<al_ir::Expr> {
    Ok(al_ir::Expr::Builtin {
        id: super::call::builtin_id("Variant.Into#1")?,
        receiver: None,
        args: vec![
            al_ir::Arg::Value(value),
            al_ir::Arg::Value(al_ir::Expr::Const(al_ir::Const::Integer(code))),
        ],
        ret_used: true,
    })
}

impl super::Lowerer<'_> {
    /// The elements of `x in [...]`, each converted to the selector's type where the matrix pins it (`matrix_set_elem`).
    pub(super) fn in_set_elems(
        &mut self,
        selector: &al_syntax::SyntaxNode,
        set: &al_syntax::SyntaxNode,
    ) -> super::L<Vec<al_ir::SetElem>> {
        let sel = self.ty_of(selector);
        set.children()
            .map(|e| match self.matrix_set_elem(Family::CmpIn, &sel, &e)? {
                Some(x) => Ok(x),
                None => self.set_elem(&e),
            })
            .collect()
    }

    /// The operands of a comparison: a one-character literal compared with a Char is a Char, `C > 'A'` with C = 'a' is true
    /// (corpus:"LT ScT Char"/Char_Arithmetic `gt`). A Char against a Text variable compares as texts
    /// (`al_builtins::conv::compare_cell`). Other operands are as they are.
    pub(super) fn char_literal_comparison(
        &mut self,
        op: &str,
        kids: &[al_syntax::SyntaxNode],
        l: al_ir::Expr,
        r: al_ir::Expr,
    ) -> super::L<(al_ir::Expr, al_ir::Expr)> {
        let literal = crate::check::one_char_literal;
        let char_pair = matches!(self.ty_ref(&kids[0]), Ty::Char) && literal(&kids[1])
            || matches!(self.ty_ref(&kids[1]), Ty::Char) && literal(&kids[0]);
        if !matches!(op, "=" | "<>" | "<" | "<=" | ">" | ">=") || !char_pair {
            return Ok((l, r));
        }
        let text = Ty::Text(None);
        Ok(if literal(&kids[0]) {
            (self.convert_to(&Ty::Char, &text, l)?, r)
        } else {
            (l, self.convert_to(&Ty::Char, &text, r)?)
        })
    }
}
