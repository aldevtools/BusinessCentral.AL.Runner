//! Which Label or TextConst goes into a Variant as a TextConstant, and at which places of a routine: the one owner.
//!
//! The kind depends on the declaration (`HeldText`) and on the place (`TextConstantSite`). Parentheses do not change it.
//! A TextConst with more than one language goes in with its texts, so that a later read takes the language in force
//! there (`Value::TextConst`, `TextConstFrom::Languages`).

use al_builtins::assumptions::Assumption;

use super::*;

/// Where a Label or TextConst goes into a Variant (`Lowerer::text_constant_into_variant`).
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum TextConstantSite {
    /// `V := X` with `V` a local Variant variable.
    AssignToLocalVariant,
    /// `R := X` with `R` the named return value.
    AssignToNamedReturn,
    /// `A[i] := X` with `A` a local one-dimension array of Variant.
    AssignToLocalVariantElement,
    /// A by-value Variant parameter of a `local procedure` of the same object with no attribute, called bare.
    ArgumentOfSameObjectProcedure,
    /// A by-value Variant parameter of a procedure whose only attribute is `[IntegrationEvent]`.
    ArgumentOfIntegrationEvent,
    /// `exit(X)`.
    ExitOfProcedure,
    /// Anywhere else: an interface or another object's procedure, a global or a field.
    Other,
}

/// A Label or TextConst on its way into a Variant as a TextConstant.
pub(crate) struct HeldText {
    textconst: bool,
    /// The runner gave a Text at this place before the assumption (`TextConstFrom::WasText`).
    was_text: bool,
    /// The language codes and texts of a TextConst that has more than one, in declaration order.
    languages: Option<Vec<(String, String)>>,
}

impl Lowerer<'_> {
    /// Whether the value `node` put into a Variant (`target`) at `site` is a TextConstant there (`IsTextConstant`, no
    /// `IsText`), and which one; `None` keeps the lowered value, a Text.
    ///
    /// Pinned in a codeunit with `Subtype = Test`, in a procedure with no attribute or only `[Test]`, parentheses around
    /// the name or not:
    /// - a Label with a text and no property, or a TextConst with one ENU text, assigned to a local Variant
    ///   (corpus:"Test Ternary Contracts"/QW_Ternary_LabelIntoVariant, corpus:"LT VaM Is Matrix"/Simple_Kinds,
    ///   corpus:"LT VaT TextConst"/TextConst_In_Variant);
    /// - a global TextConst with one ENU text handed to a by-value Variant parameter of a `local procedure` of the same
    ///   object with no attribute, called bare (corpus:"LT VaT TextConst"/VariantArg);
    /// - the other rows of `pinned_global` (the assumption `TextConstantIntoVariant`).
    ///
    /// Any other TextConst named without parentheses is refused. Everything else keeps the earlier answer, a Text.
    pub(crate) fn text_constant_into_variant(
        &self,
        target: &Ty,
        node: &SyntaxNode,
        site: TextConstantSite,
    ) -> L<Option<HeldText>> {
        if !matches!(target, Ty::Variant) {
            return Ok(None);
        }
        // Every site that puts a value into a Variant comes here: an interface of a list family refuses.
        self.multi_extends_into_variant(target, node)?;
        let mut inner = node.clone();
        while inner.kind() == SyntaxKind::ParenExpr {
            match inner.children().next() {
                Some(child) => inner = child,
                None => break,
            }
        }
        let bare = inner == *node;
        let (global, textconst, plain, empty, languages) = match self.res(&inner) {
            Some(Res::Local(n)) => (
                false,
                self.local_textconsts.contains(n),
                self.local_plain_text_constants.contains(n),
                false,
                self.local_textconst_languages.get(n),
            ),
            Some(Res::Global(n)) => (
                true,
                self.global_textconsts.contains(n),
                self.global_plain_text_constants.contains(n),
                self.global_empty_text_constants.contains(n),
                self.global_textconst_languages.get(n),
            ),
            _ => return Ok(None),
        };
        let enu_dan = textconst
            && languages.is_some_and(|l| {
                matches!(l.as_slice(), [(a, x), (b, y)] if a == "ENU" && b == "DAN" && !x.is_empty() && !y.is_empty())
            });
        let held = |was_text: bool| HeldText {
            textconst,
            was_text,
            languages: languages.filter(|_| enu_dan).cloned(),
        };
        let Some(test_attribute) = self.test_codeunit_routine() else {
            return Self::unpinned_text_constant(textconst, bare);
        };
        // The two rows that ran without the assumption: a `[Test]` procedure, no parentheses.
        let proven = test_attribute
            && bare
            && match site {
                TextConstantSite::AssignToLocalVariant => plain,
                TextConstantSite::ArgumentOfSameObjectProcedure => plain && textconst && global,
                _ => false,
            };
        if proven {
            return Ok(Some(held(false)));
        }
        if (site == TextConstantSite::AssignToLocalVariant && plain)
            || (global && Self::pinned_global(site, textconst, plain, enu_dan))
        {
            // A Label, and a name in parentheses, was a Text here before the assumption: the value marks the test at
            // the read that answers differently (`conv::text_constant`). A bare TextConst was refused: the run is marked.
            let was_text = !textconst || !bare;
            if !was_text {
                self.assume(Assumption::TextConstantIntoVariant);
            }
            return Ok(Some(held(was_text)));
        }
        // An empty Label or TextConst (`shared::empty_text_constant`): a global assigned to a local Variant in a test routine
        // (VerbatimLiteralDeclarations.al:109, :144).
        if empty && bare && test_attribute && site == TextConstantSite::AssignToLocalVariant {
            return Ok(Some(held(false)));
        }
        Self::unpinned_text_constant(textconst, bare)
    }

    /// The places measured for a global declaration (the assumption `TextConstantIntoVariant`). `plain` is a Label with a
    /// text and no property, or a TextConst with one ENU text; `enu_dan` a TextConst with an ENU and a DAN text.
    fn pinned_global(site: TextConstantSite, textconst: bool, plain: bool, enu_dan: bool) -> bool {
        let label = !textconst && plain;
        let textconst_enu = textconst && plain;
        match site {
            TextConstantSite::AssignToLocalVariant => enu_dan,
            TextConstantSite::AssignToNamedReturn => label,
            TextConstantSite::AssignToLocalVariantElement
            | TextConstantSite::ArgumentOfIntegrationEvent
            | TextConstantSite::ExitOfProcedure => label || enu_dan,
            TextConstantSite::ArgumentOfSameObjectProcedure => label || textconst_enu || enu_dan,
            TextConstantSite::Other => false,
        }
    }

    /// A TextConst named without parentheses at a place or of a form the corpus does not pin is refused; in parentheses it
    /// keeps the earlier answer, a Text, as every Label does.
    fn unpinned_text_constant(textconst: bool, bare: bool) -> L<Option<HeldText>> {
        if textconst && bare {
            return Err("a TextConst in a Variant at a place or of a form the corpus does not pin".into());
        }
        Ok(None)
    }

    /// For a procedure of a codeunit with `Subtype = Test`: whether its only attribute is `[Test]` (`true`) or it has no
    /// attribute (`false`). `None` for every other routine.
    fn test_codeunit_routine(&self) -> Option<bool> {
        let obj = &self.ws.objects[self.oi];
        let test_codeunit = obj.kind == ObjKind::Codeunit
            && self
                .ws
                .object_ast(self.oi)
                .properties()
                .any(|p| p.name().eq_ignore_ascii_case("Subtype") && p.value_text().eq_ignore_ascii_case("Test"));
        let r = self.routine_nodes.get(self.oi).get(self.routine_idx)?;
        if !test_codeunit || r.syntax().kind() != SyntaxKind::Procedure {
            return None;
        }
        let attrs: Vec<_> = r.attributes().map(|a| a.name()).collect();
        match attrs.as_slice() {
            [] => Some(false),
            [a] if a.eq_ignore_ascii_case("Test") => Some(true),
            _ => None,
        }
    }

    /// Where an argument of the call of routine `routine` of object `object` goes; `bare` says the call names no receiver.
    pub(crate) fn argument_site(
        &self,
        object: usize,
        routine: usize,
        bare: bool,
        same_instance: bool,
    ) -> TextConstantSite {
        let integration_event = self.routine_nodes.get(object).get(routine).is_some_and(|r| {
            let attrs: Vec<_> = r.attributes().map(|a| a.name()).collect();
            matches!(attrs.as_slice(), [a] if a.eq_ignore_ascii_case("IntegrationEvent"))
        });
        let (local, has_attributes) = self.callee_shape(object, routine);
        if integration_event {
            TextConstantSite::ArgumentOfIntegrationEvent
        } else if bare && ir::is_same_object_procedure_argument(object == self.oi, same_instance, local, has_attributes)
        {
            TextConstantSite::ArgumentOfSameObjectProcedure
        } else {
            TextConstantSite::Other
        }
    }

    /// Where `target := source` (`kids`) puts its value.
    fn assignment_site(&self, op: Option<SyntaxKind>, kids: &[SyntaxNode]) -> TextConstantSite {
        if op != Some(SyntaxKind::Assign) {
            return TextConstantSite::Other;
        }
        let local = |n: &SyntaxNode| match (n.kind(), self.res(n)) {
            (SyntaxKind::NameRef, Some(Res::Local(name))) => Some(name),
            _ => None,
        };
        let variant_var = |name: &String| self.local_variant_vars.contains(name);
        if let Some(name) = local(&kids[0]) {
            if self.named_ret.is_some() && self.locals.get(name).copied() == self.named_ret {
                return TextConstantSite::AssignToNamedReturn;
            }
            if variant_var(name) {
                return TextConstantSite::AssignToLocalVariant;
            }
        }
        if kids[0].kind() == SyntaxKind::IndexExpr
            && kids[0]
                .children()
                .next()
                .and_then(|base| local(&base))
                .is_some_and(variant_var)
        {
            return TextConstantSite::AssignToLocalVariantElement;
        }
        TextConstantSite::Other
    }

    /// `target := source` (`kids`) with `value` the lowered source: the TextConstant a Variant then holds
    /// (`text_constant_into_variant`), or `None` for every other assignment.
    pub(crate) fn text_constant_assigned(
        &self,
        op: Option<SyntaxKind>,
        kids: &[SyntaxNode],
        target: &Ty,
        value: &ir::Expr,
    ) -> L<Option<ir::Expr>> {
        match self.text_constant_into_variant(target, &kids[1], self.assignment_site(op, kids))? {
            Some(held) => Ok(Some(self.text_constant(value.clone(), held)?)),
            None => Ok(None),
        }
    }

    /// `value` as the exit value `node` of a routine that returns `decl`.
    pub(crate) fn text_constant_exit(&self, decl: &Ty, node: &SyntaxNode, value: ir::Expr) -> L<ir::Expr> {
        match self.text_constant_into_variant(decl, node, TextConstantSite::ExitOfProcedure)? {
            Some(held) => self.text_constant(value, held),
            None => Ok(value),
        }
    }

    /// `value`, the text of a Label or TextConst, as the TextConstant a Variant holds.
    pub(crate) fn text_constant(&self, value: ir::Expr, held: HeldText) -> L<ir::Expr> {
        let text = |s: String| ir::Arg::Value(ir::Expr::Const(ir::Const::Text(s)));
        let mut args = vec![
            ir::Arg::Value(value),
            ir::Arg::Value(ir::Expr::Const(ir::Const::Boolean(held.textconst))),
            ir::Arg::Value(ir::Expr::Const(ir::Const::Boolean(held.was_text))),
        ];
        for (code, translation) in held.languages.into_iter().flatten() {
            args.push(text(code));
            args.push(text(translation));
        }
        Ok(ir::Expr::Builtin {
            id: super::call::builtin_id("Variant.FromTextConstant#1")?,
            receiver: None,
            args,
            ret_used: true,
        })
    }
}
