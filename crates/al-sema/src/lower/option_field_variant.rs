//! An Option field with an OptionCaption put into a Variant keeps its captions, as `Format` of the field shows them: a
//! Variant then formats as the caption in formats 0 and 1 (corpus PR 1861, format-evaluate/OptionEnumTextConversion.al:147-205,
//! assumption `variant-of-option-field-caption`). The Variant holds the value with both lists (`Variant.FromOptionField#1`);
//! the run marks the assumption only where a reader reads a caption (al-builtins `conv::option_field_variant`). Only the
//! places the probe measured carry the captions: a declared local Variant and a by-value Variant parameter of a procedure of a
//! codeunit called through a codeunit variable. Every other place keeps main's value. Entry point: `option_field_into_variant`.
use super::*;

/// Where a Variant gets the field's value, as far as the probe measured it.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(crate) enum VariantPlace {
    /// A variable of the routine's `var` section, assigned (`V := Row.Opt`, OptionEnumTextConversion.al:164, :199).
    DeclaredLocal,
    /// A by-value Variant parameter of a procedure without attributes of another codeunit, called through a codeunit variable
    /// (`Helper.FormatsOf(Observer, 'param', Row.Opt)`, :165 with :53).
    ParameterOfCodeunitVariable,
    /// Any other place: main's value.
    Other,
}

impl VariantPlace {
    /// The place of a by-value argument of a procedure call: `receiver` is the kind of the object variable the call goes
    /// through, `same_object` whether the callee is in the caller's object, `attributes` whether it declares any.
    pub(crate) fn of_argument(receiver: Option<ObjKind>, same_object: bool, attributes: bool) -> Self {
        if receiver == Some(ObjKind::Codeunit) && !same_object && !attributes {
            VariantPlace::ParameterOfCodeunitVariable
        } else {
            VariantPlace::Other
        }
    }
}

impl Lowerer<'_> {
    /// `value`, the lowered `node`, for a slot of type `target` at `place`: an Option field named directly (not one of its
    /// members), that its own table of this app declares, whose literal OptionCaption has an entry per member, differs from them
    /// and fits its MaxLength, and that no table extension changes, put into a Variant at a measured [`VariantPlace`], carries
    /// its source captions (`format_option_captions`, the plain form) next to its member names, its table's number and its
    /// own; the value keeps its ordinal. Every other value, target and place is `value` unchanged.
    pub(crate) fn option_field_into_variant(
        &mut self,
        place: VariantPlace,
        target: &Ty,
        node: &SyntaxNode,
        value: ir::Expr,
    ) -> L<ir::Expr> {
        let measured_place = matches!(
            place,
            VariantPlace::DeclaredLocal | VariantPlace::ParameterOfCodeunitVariable
        );
        if !(measured_place && matches!(target, Ty::Variant) && node.kind() != SyntaxKind::ScopeExpr) {
            return Ok(value);
        }
        let Some((table, field)) = self.captioned_field(node) else {
            return Ok(value);
        };
        // The captions only ever add to main's value: a caption the lowering cannot read leaves main's value.
        let Ok(captions) = self.format_option_captions(true, false, node) else {
            return Ok(value);
        };
        Ok(ir::Expr::Builtin {
            id: super::call::builtin_id("Variant.FromOptionField#1")?,
            receiver: None,
            args: vec![
                ir::Arg::Value(captions),
                ir::Arg::Value(value),
                ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(table))),
                ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(field))),
                ir::Arg::Value(ir::Expr::Const(ir::Const::Boolean(
                    place == VariantPlace::DeclaredLocal,
                ))),
            ],
            ret_used: true,
        })
    }

    /// The numbers of the table and of the Option field `node` names, when the field is of the measured kind
    /// ([`Self::option_field_into_variant`]); `None` for every other node.
    fn captioned_field(&mut self, node: &SyntaxNode) -> Option<(i32, i32)> {
        let Some((_, super::stmt::OptionCaptions::Caption)) = self.option_field_captions(node) else {
            return None;
        };
        let Some(Res::Field { table, id: field }) = self.res(node).cloned() else {
            return None;
        };
        let same_app = self.ws.objects[table].app == self.ws.objects[self.oi].app;
        let f = self.members[table].fields.iter().find(|f| f.id == field)?;
        let own_field = f.declared_in == Some(table) && !f.modified;
        let fits = f
            .properties
            .iter()
            .find(|(k, _)| k.eq_ignore_ascii_case("OptionCaption"))
            .is_some_and(|(_, text)| !al_syntax::ast::text_over_max_length(text));
        if !(same_app && own_field && fits) {
            return None;
        }
        let table = self.ws.objects[table].id.and_then(|id| i32::try_from(id).ok())?;
        Some((table, i32::try_from(field).ok()?))
    }

    /// `value`, the lowered argument `node`, converted for a by-value parameter of type `target`, with the captions of
    /// [`Self::option_field_into_variant`].
    pub(crate) fn converted_arg(
        &mut self,
        place: VariantPlace,
        target: &Ty,
        node: &SyntaxNode,
        value: ir::Expr,
    ) -> L<ir::Expr> {
        let value = self.option_field_into_variant(place, target, node, value)?;
        self.convert_arg(target, self.ty_ref(node), value)
    }

    /// `value`, the lowered right side `node` of an assignment to `assigned`, converted for a target of type `target`, with
    /// the captions of [`Self::option_field_into_variant`].
    pub(crate) fn converted_assigned(
        &mut self,
        assigned: &ir::Place,
        target: &Ty,
        node: &SyntaxNode,
        value: ir::Expr,
    ) -> L<ir::Expr> {
        let place = match assigned {
            ir::Place::Local(s) if self.is_var_section_slot(*s) => VariantPlace::DeclaredLocal,
            _ => VariantPlace::Other,
        };
        let value = self.option_field_into_variant(place, target, node, value)?;
        self.convert_assigned(target, self.ty_ref(node), value)
    }
}
