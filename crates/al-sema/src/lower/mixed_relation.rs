//! The arms of a `TableRelation` that `modify` blocks of table extensions mix from arms with and without conditions.
//!
//! The arms stand in order, the table's own first and then each extension's, and the first one whose condition holds
//! decides, an arm without a condition always (corpus:"Test TableExt Field Relation", the PYD_ModifyTableRelation_ cells).
//! Only Validate is measured, so the arms go to `ir::Field::relation_mixed` and no other reader of a relation gets them.
//! A rename gets the arms of each text apart (`ir::Field::relation_by_text`): it only asks which rows an arm could reach.
//! Entry points: `mixed_relation_arms`, `relation_arms_by_text`.
use super::*;

/// What one `TableRelation` text ends in.
#[derive(Clone, Copy)]
enum Ends {
    /// `T`: one arm without a condition.
    Plain,
    /// `if (..) T` and `if (..) T else if (..) U`.
    Condition,
    /// `if (..) T else U`.
    Else,
}

impl Ends {
    fn of(arms: &[ir::RelationArm]) -> Option<Ends> {
        let last = arms.last()?;
        Some(match (arms.len(), last.conditions.is_empty()) {
            (_, false) => Ends::Condition,
            (1, true) => Ends::Plain,
            (_, true) => Ends::Else,
        })
    }
}

/// The mixes the corpus measures, the table's own text first:
/// - a condition, then one text without (corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseConditional_ExtUnconditional_XY,
///   corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseConditional_ExtUnconditional_Z), or two
///   (corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_TwoExtensions_Unconditional_XY,
///   corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_TwoExtensions_Unconditional_Z);
/// - an else arm, then a condition (corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseElseArm_ExtConditional_XY,
///   corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseElseArm_ExtConditional_Z);
/// - no condition, then an else arm (corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseUnconditional_ExtElseArm_XY,
///   corpus:"Test TableExt Field Relation"/PYD_ModifyTableRelation_BaseUnconditional_ExtElseArm_Z).
fn measured_mix(texts: &[Ends]) -> bool {
    matches!(
        texts,
        [Ends::Condition, Ends::Plain]
            | [Ends::Condition, Ends::Plain, Ends::Plain]
            | [Ends::Else, Ends::Condition]
            | [Ends::Plain, Ends::Else]
    )
}

impl Lowerer<'_> {
    /// The arms of field `f` of table `oi` when its relation is one of the measured mixes, else none.
    pub(super) fn mixed_relation_arms(&self, oi: usize, f: &crate::members::FieldInfo) -> Vec<ir::RelationArm> {
        if !self.declared_as_measured(oi, f) {
            return Vec::new();
        }
        let parts: Vec<Vec<ir::RelationArm>> = f
            .relation_texts()
            .map(|(text, scope)| self.relation_arms_of(oi, false, text, scope))
            .collect();
        let ends: Option<Vec<Ends>> = parts.iter().map(|p| Ends::of(p)).collect();
        if !ends.is_some_and(|e| measured_mix(&e)) || !parts.iter().flatten().all(|a| self.arm_as_measured(oi, a)) {
            return Vec::new();
        }
        parts.into_iter().flatten().collect()
    }

    /// The arms of every text of field `f` of table `oi` that is readable alone, when several set its relation.
    pub(super) fn relation_arms_by_text(&self, oi: usize, f: &crate::members::FieldInfo) -> Vec<ir::RelationArm> {
        let texts: Vec<_> = f.relation_texts().collect();
        if texts.len() < 2 {
            return Vec::new();
        }
        let arms_of = |&(text, scope): &(&str, Option<usize>)| {
            let arms = self.relation_arms_of(oi, false, text, scope);
            if arms.is_empty() {
                self.relation_arms_of(oi, true, text, scope)
            } else {
                arms
            }
        };
        texts.iter().flat_map(arms_of).collect()
    }

    /// A Code field with a value, declared by the table itself with a relation of its own, which extensions of the table's
    /// app change (corpus:table:"LT PYD Rel Base"). Two extensions stand in the order of their object ids as well as in
    /// the runner's order: the corpus does not separate the two (corpus:tableextension:"LT PYD Rel Ext One",
    /// corpus:tableextension:"LT PYD Rel Ext Two").
    fn declared_as_measured(&self, oi: usize, f: &crate::members::FieldInfo) -> bool {
        let Some(((_, None), modifies)) = f.relations.split_first() else {
            return false;
        };
        let Some(extensions) = modifies.iter().map(|(_, e)| *e).collect::<Option<Vec<usize>>>() else {
            return false;
        };
        f.declared_in == Some(oi)
            && f.class == crate::members::FieldClass::Normal
            && matches!(f.ty, Ty::Code(_))
            && extensions
                .iter()
                .all(|&e| self.ws.objects[e].app == self.ws.objects[oi].app)
            && extensions
                .windows(2)
                .all(|w| self.ws.objects[w[0]].id < self.ws.objects[w[1]].id)
    }

    /// An arm that names a table of the app of table `oi` alone, without where(), under no condition or one
    /// `Field = const(Member)` on an Option field with a value.
    fn arm_as_measured(&self, oi: usize, arm: &ir::RelationArm) -> bool {
        let same_app = arm
            .table
            .is_some_and(|t| self.ws.objects[t].app == self.ws.objects[oi].app);
        let condition = match arm.conditions.as_slice() {
            [] => true,
            [c] => {
                let field = &self.members[oi].fields[c.field];
                !c.filter
                    && c.assumes.is_none()
                    && matches!(field.ty, Ty::Option(_))
                    && field.class == crate::members::FieldClass::Normal
            }
            _ => false,
        };
        same_app
            && condition
            && arm.field.is_none()
            && arm.assumes.is_empty()
            && arm.wheres.as_ref().is_some_and(Vec::is_empty)
    }
}
