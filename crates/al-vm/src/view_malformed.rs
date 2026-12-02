//! A view given to `Record.SetView` that main's view reader refuses or reads otherwise than BC (al-runner issue 9990). Not
//! pinned yet: corpus PR 1838, tests/al-language/record/views/SetViewMalformed.al, codeunit "LT SetView Malformed"
//! (assumption `set-view-malformed-record`). Measured on BC 27.5, 28.5 and 29.0 for a Record of a table in the database, the
//! raising cells inside `asserterror` with no TryFunction running. Each shape below is a cell of that file:
//!
//! - BC raises `Invalid expression of type: table view.` and the view (`views::invalid_view`, code `DB:Ok`) at the call and
//!   keeps the record's view: `WHERE()` and `WHERE( )` (also after `SORTING(Code)` and `VERSION(1) SORTING(Code)`); one
//!   condition without `=` (`WHERE(Customer No.)`), with an empty name (`WHERE(=FILTER(X))`), with nothing after `=`
//!   (`WHERE(Customer No.=)`), with no `(` after `=` (`WHERE(Customer No.=C1)`, `WHERE(NoSuchField=X1)`,
//!   `WHERE(NFILTER(o.=X1))`), with `FILTERS(` (`WHERE(Customer No.=FILTERS(C1))`); a misspelled part
//!   (`WHERES(..)`, `SORTIN(Code) WHERE(..)`); `WHERE` without its parenthesis (`WHERE Customer No.=FILTER(C1)`).
//! - BC drops a FILTER condition on a name of no field that is one of two conditions
//!   (`WHERE(Customer No.=FILTER(C1),NoSuchField=FILTER(X))`, either order), and the one condition of a name with an unbalanced
//!   parenthesis (`WHERE(NoSuch(o=FILTER(X))`, `WHERE(NoSuch)o=FILTER(X))`): BC reads the name up to `=`.
//! - BC reads a name that starts exactly one field name, before a blank, as that field (`WHERE(Customer=FILTER(C1))` filters
//!   `Customer No.`).
//! - `FILTER()` on a Code field sets the filter GetView and GetFilters write as `==`, which keeps every row (as on a Text
//!   field, `view_empty.rs`).
//!
//! Every other view, a temporary record, RecordRef.SetView, FilterPageBuilder.SetView and an object's view keep main's
//! reading (`views::set_view_in`); so does a raising shape while a TryFunction whose result is used runs.

use crate::Session;
use crate::views::{invalid_view, split_top, view_parts};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::native::Signal;
use al_builtins::value::{RecordState, RtType};
use al_data::TableDef;
use std::cell::RefCell;
use std::rc::Rc;

/// What a measured view does instead of main's reading.
#[derive(Debug, PartialEq, Eq)]
enum Measured {
    /// BC raises the invalid view error.
    Invalid,
    /// BC sets the view main reads from this text.
    ReadAs(String),
    /// BC sets `FILTER()` on this Code field and nothing else.
    EmptyCodeFilter(usize),
}

impl Session {
    /// `Record.SetView`: a measured view of the module comment as BC reads it, every other one by `set_view`.
    pub(crate) fn record_set_view(
        &mut self,
        rec: &Rc<RefCell<RecordState>>,
        t: &TableDef,
        view: &str,
    ) -> Result<(), Signal> {
        let measured = match rec.borrow().temporary {
            false => self.measured_view(t, view),
            true => None,
        };
        let measured = match measured {
            Some(Measured::Invalid) if !self.tx.used_tries.is_empty() => None,
            other => other,
        };
        let Some(measured) = measured else {
            return self.set_view(rec, t, view);
        };
        assume(Assumption::SetViewMalformedRecord);
        match measured {
            Measured::Invalid => Err(invalid_view(view)),
            Measured::ReadAs(read) => self.set_view(rec, t, &read),
            Measured::EmptyCodeFilter(field) => {
                self.set_view(rec, t, "")?;
                let mut r = rec.borrow_mut();
                let group = r.filter_group;
                r.filters.push(FieldFilter {
                    lang: al_builtins::filter::filter_language(),
                    field,
                    expr: FilterExpr::EmptyViewValue,
                    group,
                });
                Ok(())
            }
        }
    }

    /// The measured shape `view` has on table `t`, or `None` (main's reading).
    fn measured_view(&self, t: &TableDef, view: &str) -> Option<Measured> {
        let Some(parts) = view_parts(view) else {
            return self.unbalanced_name(t, view);
        };
        let words: Vec<&str> = parts.iter().map(|(w, _)| w.as_str()).collect();
        match (words.as_slice(), parts.last().map(|(_, inner)| *inner)) {
            (["WHERE"], Some(inner)) if inner.trim().is_empty() => Some(Measured::Invalid),
            (["SORTING", "WHERE"], Some(inner)) if inner.trim().is_empty() && self.known_fields(t, parts[0].1) => {
                Some(Measured::Invalid)
            }
            (["VERSION", "SORTING", "WHERE"], Some(inner))
                if inner.trim().is_empty() && parts[0].1.trim() == "1" && self.known_fields(t, parts[1].1) =>
            {
                Some(Measured::Invalid)
            }
            (["WHERE"], Some(inner)) => self.measured_conditions(t, inner),
            (["WHERES"], Some(inner)) if self.one_known_filter(t, inner) => Some(Measured::Invalid),
            (["SORTIN", "WHERE"], Some(inner))
                if self.known_fields(t, parts[0].1) && self.one_known_filter(t, inner) =>
            {
                Some(Measured::Invalid)
            }
            ([word], Some(value))
                if where_without_parenthesis(word).is_some_and(|name| self.view_field(t, name).is_ok())
                    && !value.contains(['(', ')', ',']) =>
            {
                Some(Measured::Invalid)
            }
            _ => None,
        }
    }

    /// The measured shape of the conditions `inner` of a view that is one WHERE part.
    fn measured_conditions(&self, t: &TableDef, inner: &str) -> Option<Measured> {
        let items = split_top(inner, ',');
        match items.as_slice() {
            [item] => self.measured_condition(t, item),
            [first, second] => {
                let dropped = |i: &str| {
                    i.split_once('=').is_some_and(|(n, c)| {
                        let n = n.trim();
                        self.view_field(t, n).is_err()
                            && self.prefix_field(t, n).is_none()
                            && keyword(c) == Some("FILTER")
                            && crate::view_unknown::droppable_unknown(n, c)
                    })
                };
                match (dropped(first), dropped(second)) {
                    (true, false) if self.one_known_filter(t, second) => {
                        Some(Measured::ReadAs(format!("WHERE({second})")))
                    }
                    (false, true) if self.one_known_filter(t, first) => {
                        Some(Measured::ReadAs(format!("WHERE({first})")))
                    }
                    _ => None,
                }
            }
            _ => None,
        }
    }

    /// The measured shape of the one condition `item` of a view that is one WHERE part.
    fn measured_condition(&self, t: &TableDef, item: &str) -> Option<Measured> {
        let Some((name, cond)) = item.split_once('=') else {
            // `WHERE(Customer No.)`.
            return self.view_field(t, item.trim()).is_ok().then_some(Measured::Invalid);
        };
        let (name, cond) = (name.trim(), cond.trim());
        let known = self.view_field(t, name).ok();
        match (known, keyword(cond)) {
            // `WHERE(=FILTER(X))`.
            (_, Some("FILTER")) if name.is_empty() => Some(Measured::Invalid),
            // `WHERE(Customer No.=)`.
            (Some(_), _) if cond.is_empty() => Some(Measured::Invalid),
            // `WHERE(Customer No.=C1)`, `WHERE(NoSuchField=X1)`, `WHERE(NFILTER(o.=X1))`.
            (_, None) if !cond.is_empty() && !cond.contains('(') => Some(Measured::Invalid),
            // `WHERE(Customer No.=FILTERS(C1))`.
            (Some(_), Some("FILTERS")) if filter_value(cond).is_some() => Some(Measured::Invalid),
            // `WHERE(Customer No.=FILTER())` on a Code field.
            (Some(pos), Some("FILTER"))
                if matches!(t.fields[pos].ty, RtType::Code(_)) && filter_value(cond) == Some("") =>
            {
                Some(Measured::EmptyCodeFilter(pos))
            }
            // `WHERE(Customer=FILTER(C1))`.
            (None, Some("FILTER")) if filter_value(cond).is_some_and(|v| !v.is_empty()) => {
                let pos = self.prefix_field(t, name)?;
                Some(Measured::ReadAs(format!("WHERE({}={cond})", t.fields[pos].name)))
            }
            _ => None,
        }
    }

    /// The one field whose name starts with `name` and a blank (`Customer` for `Customer No.`), when no other field's name
    /// does.
    fn prefix_field(&self, t: &TableDef, name: &str) -> Option<usize> {
        let mut found = (0..t.fields.len()).filter(|&p| {
            t.fields[p]
                .name
                .strip_prefix(name)
                .is_some_and(|rest| rest.starts_with(' '))
        });
        match (found.next(), found.next()) {
            (Some(p), None) if !name.is_empty() => Some(p),
            _ => None,
        }
    }

    /// `WHERE(NoSuch(o=FILTER(X))` and `WHERE(NoSuch)o=FILTER(X))`: one FILTER condition on a name of no field that holds a
    /// parenthesis, which main's reader does not read. BC reads the name up to `=` and drops the condition.
    fn unbalanced_name(&self, t: &TableDef, view: &str) -> Option<Measured> {
        let view = view.trim();
        let body = view
            .get(..6)
            .filter(|w| w.eq_ignore_ascii_case("WHERE("))
            .and_then(|_| view[6..].strip_suffix(')'))?;
        let (name, cond) = body.split_once('=')?;
        let value = filter_value(cond.trim())?;
        (name.contains(['(', ')'])
            && !name.contains([',', '=', '\'', '"'])
            && keyword(cond) == Some("FILTER")
            && !value.is_empty()
            && !value.contains(['(', ')', ',', '='])
            && self.view_field(t, name.trim()).is_err())
        .then(|| Measured::ReadAs(String::new()))
    }

    /// Every name of the SORTING `inner` is a field of `t`.
    fn known_fields(&self, t: &TableDef, inner: &str) -> bool {
        inner.split(',').all(|n| self.view_field(t, n.trim()).is_ok())
    }

    /// `inner` is one condition `field=FILTER(value)` on a field of `t`, with a value.
    fn one_known_filter(&self, t: &TableDef, inner: &str) -> bool {
        let [item] = split_top(inner, ',')[..] else {
            return false;
        };
        item.split_once('=').is_some_and(|(name, cond)| {
            self.view_field(t, name.trim()).is_ok()
                && keyword(cond) == Some("FILTER")
                && filter_value(cond.trim()).is_some_and(|v| !v.is_empty() && !v.contains(['(', ')']))
        })
    }
}

/// The upper-case word before the `(` of a condition (`FILTER` of `filter(C1)`), when it is one of the measured words.
fn keyword(cond: &str) -> Option<&'static str> {
    let (word, _) = cond.trim().split_once('(')?;
    ["FILTER", "FILTERS"]
        .into_iter()
        .find(|w| word.trim().eq_ignore_ascii_case(w))
}

/// The value of a condition `WORD(value)` that ends at its closing parenthesis, with no parenthesis inside.
fn filter_value(cond: &str) -> Option<&str> {
    let (_, rest) = cond.split_once('(')?;
    let value = rest.strip_suffix(')')?;
    (!value.contains(['(', ')'])).then_some(value)
}

/// The field name of `WHERE CUSTOMER NO.=FILTER`, the word `views::view_parts` reads of `WHERE Customer No.=FILTER(C1)`:
/// `WHERE`, a blank, then a condition up to its keyword.
fn where_without_parenthesis(word: &str) -> Option<&str> {
    let (name, keyword) = word.strip_prefix("WHERE ")?.split_once('=')?;
    (keyword.trim() == "FILTER").then_some(name.trim())
}

#[cfg(test)]
mod tests {
    use super::{filter_value, keyword, where_without_parenthesis};

    #[test]
    fn the_measured_keywords_and_values_read_as_the_cells_write_them() {
        assert_eq!(keyword("filter(C1)"), Some("FILTER"));
        assert_eq!(keyword("FILTERS(C1)"), Some("FILTERS"));
        assert_eq!(keyword("CONST(C1)"), None);
        assert_eq!(keyword("C1"), None);
        assert_eq!(filter_value("FILTER()"), Some(""));
        assert_eq!(filter_value("FILTER(X))"), None);
        assert_eq!(
            where_without_parenthesis("WHERE CUSTOMER NO.=FILTER"),
            Some("CUSTOMER NO.")
        );
        assert_eq!(where_without_parenthesis("WHERES"), None);
    }
}
