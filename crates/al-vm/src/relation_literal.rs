//! A `TableRelation` condition `where(F = const(X))`: X is one value of F, not a filter text; `Validate` and `Rename`
//! of the related record ask here. `Rename` also asks which row a condition is read against.
//!
//! Entry points: `where_literal`, `rename_arm_takes`.

use crate::Session;
use crate::rename::RenameRef;
use al_builtins::assumptions::{Assumption, assume, with_marks_apart};
use al_builtins::filter::FilterExpr;
use al_builtins::native::Signal;
use al_builtins::ops;
use al_builtins::value::{RtType, Value};
use al_data::{AccessContext, TableDef};
use al_ir as ir;

impl Session {
    /// The literal condition on field `pos` of `related` for `literal` (al-sema `relation::one_literal`), where the
    /// filter reading of the same condition (`text`) answers something else. `None` keeps the filter reading: both are
    /// one equality, the literal is no value of the field, or the field is a FlowField (not measured). Lookup reads the
    /// same condition as a filter on BC, so it never asks. A caller that answers by it marks
    /// `relation-where-const-is-one-literal`.
    pub(crate) fn where_literal(
        &self,
        related: &TableDef,
        pos: usize,
        text: &str,
        literal: Option<&str>,
    ) -> Option<FilterExpr> {
        let literal = literal.filter(|_| !self.is_flow_field(related.object, pos))?;
        let ty = &related.fields[pos].ty;
        let value = self.value_of_literal(literal, ty)?;
        if let Ok(FilterExpr::Eq(read)) = self.parse_filter_text(text, ty)
            && ops::compare(&read, &value).ok() == Some(std::cmp::Ordering::Equal)
        {
            return None;
        }
        Some(FilterExpr::Eq(value))
    }

    /// Whether the rename of the row `old` of `t` to `new` takes the references of `arm`, and what the filter reading of
    /// every condition answers (`None`: it refuses the rename). BC reads a condition on a primary key field against the
    /// row before the rename, plain `const()` and `filter()` alike (corpus PR 3255 and the key rename follow-up named
    /// in the assumption; corpus PR 3242 measures the `Validate` reading of a literal).
    pub(crate) fn rename_arm_takes(
        &self,
        t: &TableDef,
        arm: &ir::RelationArm,
        old: &[Value],
        new: &[Value],
    ) -> Result<(bool, Option<bool>), Signal> {
        let by_filter = self.arm_takes_renamed_row(t, arm, None, new);
        let literal = arm.wheres.iter().flatten().any(|w| match w {
            ir::RelationWhere::Value {
                related, text, literal, ..
            } => self.where_literal(t, *related, text, literal.as_deref()).is_some(),
            ir::RelationWhere::Field { .. } => false,
        });
        if !literal {
            let by_filter = by_filter?;
            // The row before the rename alone is measured only where both rows compare.
            let takes = self.arm_takes_renamed_row(t, arm, Some(old), new).unwrap_or(by_filter);
            return Ok((takes, Some(by_filter)));
        }
        let takes = self.arm_takes_renamed_row(t, arm, Some(old), new)?;
        Ok((takes, by_filter.ok()))
    }

    /// Marks the assumption where the two readings of a rename differ and a row of `child` holds the old key `held` in
    /// one of `companies`: only then does the reading decide what the rename writes.
    pub(crate) fn mark_literal_rename<'a>(
        &self,
        t: &TableDef,
        child: &TableDef,
        r: &RenameRef,
        mut companies: impl Iterator<Item = &'a str>,
        held: &Value,
        new: &[Value],
    ) {
        let Ok(held) = ops::convert(held.clone(), &child.fields[r.parts().1].ty) else {
            return;
        };
        let holds = companies.any(|company| {
            let cx = AccessContext {
                company: company.into(),
                user: self.cx.user.clone(),
            };
            let (rows, _) = with_marks_apart(|| self.rows_that_follow(&cx, t, child, r, held.clone(), new));
            rows.map_or(true, |rows| !rows.is_empty())
        });
        if holds {
            assume(Assumption::RelationWhereConstIsOneLiteral);
        }
    }

    /// `literal` as a value of `ty`: the member of that name of an Option or Enum (blanks count, case does not), or the
    /// text itself converted to a Code or Text field.
    fn value_of_literal(&self, literal: &str, ty: &RtType) -> Option<Value> {
        let names = |name: &str| name.to_lowercase() == literal.to_lowercase();
        match ty {
            RtType::Option(members) => {
                let at = members.iter().position(|m| names(m))?;
                Some(Value::Option(i32::try_from(at).ok()?, members.clone()))
            }
            RtType::Enum(object) => {
                let values = &self.engine.program.objects[*object as usize].enum_values;
                let (ordinal, _) = values.iter().find(|(_, m)| names(m))?;
                Some(Value::Enum(*object, *ordinal))
            }
            RtType::Code(_) | RtType::Text(_) => ops::convert(Value::Text(literal.into()), ty).ok(),
            _ => None,
        }
    }
}
