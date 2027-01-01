//! A `TableRelation` condition `where(F = const(X))` in `Validate`: X is one value of F, not a filter text.
//!
//! Entry points: `relation_literal`.

use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::FilterExpr;
use al_builtins::ops;
use al_builtins::value::{RtType, Value};

impl Session {
    /// The condition `Validate` puts on the related field for `literal` (al-sema `relation::one_literal`), where the
    /// filter reading of the same condition (`text`) answers something else. `None` keeps the filter reading: both are
    /// one equality, or the literal is no value of `ty`. Lookup reads the same condition as a filter on BC, so only the
    /// `Validate` check asks here.
    pub(crate) fn relation_literal(&self, literal: &str, text: &str, ty: &RtType) -> Option<FilterExpr> {
        let value = self.value_of_literal(literal, ty)?;
        if let Ok(FilterExpr::Eq(read)) = self.parse_filter_text(text, ty)
            && ops::compare(&read, &value).ok() == Some(std::cmp::Ordering::Equal)
        {
            return None;
        }
        assume(Assumption::RelationWhereConstIsOneLiteral);
        Some(FilterExpr::Eq(value))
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
