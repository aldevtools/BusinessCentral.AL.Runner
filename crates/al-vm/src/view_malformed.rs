//! A view given to `Record.SetView` that main's view reader refuses or reads otherwise than BC (al-runner issue 9990). Not
//! pinned yet: corpus PR 1838, tests/al-language/record/views/SetViewMalformed.al, codeunit "LT SetView Malformed"
//! (assumption `set-view-malformed-record`). Measured on BC 27.5, 28.5 and 29.0 for a Record of a table in the database, the
//! raising cells inside `asserterror` with no TryFunction or guarded Codeunit.Run running. Each shape below is a cell of that
//! file, served only in the forms the cells write: the words `WHERE`, `SORTING`, `VERSION`, `WHERES`, `SORTIN`, `FILTER` and
//! `FILTERS` in upper case, a field by its own name (`Customer No.`, `Code`), a name of no field as `NoSuchField` or
//! `NFILTER(o.` (no `Field<n>`), and a value of ASCII letters and digits (`C1`, `X1`, `X`):
//!
//! - BC raises `Invalid expression of type: table view.` and the view (`views::invalid_view`, code `DB:Ok`) at the call and
//!   keeps the record's view: `WHERE()` and `WHERE( )` (also `WHERE()` after `SORTING(Code)` and `VERSION(1) SORTING(Code)`);
//!   one condition without `=` (`WHERE(Customer No.)`), with an empty name (`WHERE(=FILTER(X))`), with nothing after `=`
//!   (`WHERE(Customer No.=)`), with a value and no keyword (`WHERE(Customer No.=C1)`, `WHERE(NoSuchField=X1)`,
//!   `WHERE(NFILTER(o.=X1))`), with `FILTERS(` (`WHERE(Customer No.=FILTERS(C1))`); a misspelled part
//!   (`WHERES(..)`, `SORTIN(Code) WHERE(..)`); `WHERE` without its parenthesis (`WHERE Customer No.=FILTER(C1)`).
//! - BC drops a FILTER condition on a name of no field that is one of two conditions
//!   (`WHERE(Customer No.=FILTER(C1),NoSuchField=FILTER(X))`, either order), and the one condition of a name with an unbalanced
//!   parenthesis (`WHERE(NoSuch(o=FILTER(X))`, `WHERE(NoSuch)o=FILTER(X))`): BC reads the name up to `=`.
//! - BC reads a name that starts exactly one field name, before a blank, as that field (`WHERE(Customer=FILTER(C1))` filters
//!   `Customer No.`).
//! - `FILTER()` on a Code field sets the filter GetView and GetFilters write as `==`, which keeps every row (the type table is
//!   `view_empty::empty_filter_keeps_every_row`).
//!
//! Every other view, a temporary record, RecordRef.SetView, FilterPageBuilder.SetView and an object's view keep main's
//! reading (`views::set_view_in`); so does a raising shape while a TryFunction whose result is used (also one set aside
//! for a TestPage operation or a report merger) or a guarded Codeunit.Run runs.

use crate::Session;
use crate::view_empty::empty_filter_keeps_every_row;
use crate::view_unknown::{droppable_unknown, field_number};
use crate::views::{invalid_view, split_top, view_parts_as_written};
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
        // The raising cells run under `asserterror` with no other catcher: a used TryFunction (also one set aside for a
        // TestPage operation or a report merger, `used_try_running`) or a guarded Codeunit.Run that could trap the error
        // keeps main's reading.
        let catcher = self.used_try_running() || !self.tx.guarded_runs.is_empty();
        let measured = match measured {
            Some(Measured::Invalid) if catcher => None,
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
                    typed_equal_ends: false,
                    lang: al_builtins::filter::filter_language(),
                    field,
                    expr: FilterExpr::EmptyViewValue,
                    group,
                });
                Ok(())
            }
        }
    }

    /// The measured shape `view` has on table `t`, or `None` (main's reading). The part words are read as the view writes
    /// them: the cells write them in upper case.
    fn measured_view(&self, t: &TableDef, view: &str) -> Option<Measured> {
        let Some(parts) = view_parts_as_written(view) else {
            return self.unbalanced_name(t, view);
        };
        let words: Vec<&str> = parts.iter().map(|(w, _)| *w).collect();
        match (words.as_slice(), parts.last().map(|(_, inner)| *inner)) {
            // `WHERE()`, `WHERE( )`.
            (["WHERE"], Some("" | " ")) => Some(Measured::Invalid),
            // `SORTING(Code) WHERE()`.
            (["SORTING", "WHERE"], Some("")) if own_fields(t, parts[0].1) => Some(Measured::Invalid),
            // `VERSION(1) SORTING(Code) WHERE()`.
            (["VERSION", "SORTING", "WHERE"], Some("")) if parts[0].1 == "1" && own_fields(t, parts[1].1) => {
                Some(Measured::Invalid)
            }
            (["WHERE"], Some(inner)) => self.measured_conditions(t, inner),
            // `WHERES(Customer No.=FILTER(C1))`.
            (["WHERES"], Some(inner)) if one_own_filter(t, inner) => Some(Measured::Invalid),
            // `SORTIN(Code) WHERE(Customer No.=FILTER(C1))`.
            (["SORTIN", "WHERE"], Some(inner)) if own_fields(t, parts[0].1) && one_own_filter(t, inner) => {
                Some(Measured::Invalid)
            }
            // `WHERE Customer No.=FILTER(C1)`.
            ([word], Some(value))
                if where_without_parenthesis(word).is_some_and(|name| own_field(t, name).is_some())
                    && measured_value(value) =>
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
            // `WHERE(Customer No.=FILTER(C1),NoSuchField=FILTER(X))`, either order.
            [first, second] => match (self.dropped_of_two(t, first), self.dropped_of_two(t, second)) {
                (true, false) if one_own_filter(t, second) => Some(Measured::ReadAs(format!("WHERE({second})"))),
                (false, true) if one_own_filter(t, first) => Some(Measured::ReadAs(format!("WHERE({first})"))),
                _ => None,
            },
            _ => None,
        }
    }

    /// `NoSuchField=FILTER(X)` next to another condition: a plain name of no field (no `Field<n>`, no prefix of a field
    /// name) with a measured FILTER value.
    fn dropped_of_two(&self, t: &TableDef, item: &str) -> bool {
        item.split_once('=').is_some_and(|(n, c)| {
            let n = n.trim();
            self.unknown_name(t, n)
                && droppable_unknown(n, c)
                && keyword(c) == Some("FILTER")
                && filter_value(c.trim()).is_some_and(measured_value)
        })
    }

    /// The measured shape of the one condition `item` of a view that is one WHERE part.
    fn measured_condition(&self, t: &TableDef, item: &str) -> Option<Measured> {
        let Some((name, cond)) = item.split_once('=') else {
            // `WHERE(Customer No.)`.
            return own_field(t, item.trim()).map(|_| Measured::Invalid);
        };
        let (name, cond) = (name.trim(), cond.trim());
        let own = own_field(t, name);
        let value = filter_value(cond);
        match (own, keyword(cond)) {
            // `WHERE(=FILTER(X))`.
            (_, Some("FILTER")) if name.is_empty() && value.is_some_and(measured_value) => Some(Measured::Invalid),
            // `WHERE(Customer No.=)`.
            (Some(_), _) if cond.is_empty() => Some(Measured::Invalid),
            // `WHERE(Customer No.=C1)`, `WHERE(NoSuchField=X1)`, `WHERE(NFILTER(o.=X1))`.
            (_, None) if measured_value(unkeyed_value(name, cond)) && (own.is_some() || self.unknown_name(t, name)) => {
                Some(Measured::Invalid)
            }
            // `WHERE(Customer No.=FILTERS(C1))`.
            (Some(_), Some("FILTERS")) if value.is_some_and(measured_value) => Some(Measured::Invalid),
            // `WHERE(Customer No.=FILTER())` on a Code field.
            (Some(pos), Some("FILTER"))
                if value == Some("")
                    && matches!(t.fields[pos].ty, RtType::Code(_))
                    && empty_filter_keeps_every_row("FILTER", &t.fields[pos].ty, true) =>
            {
                Some(Measured::EmptyCodeFilter(pos))
            }
            // `WHERE(Customer=FILTER(C1))`.
            (None, Some("FILTER")) if value.is_some_and(measured_value) && self.view_field(t, name).is_err() => {
                let pos = self.prefix_field(t, name)?;
                Some(Measured::ReadAs(format!("WHERE({}={cond})", t.fields[pos].name)))
            }
            _ => None,
        }
    }

    /// A name of no field, no `Field<n>` and no prefix of a field name (`NoSuchField`, `NFILTER(o.`).
    fn unknown_name(&self, t: &TableDef, name: &str) -> bool {
        !name.is_empty()
            && field_number(name).is_none()
            && self.view_field(t, name).is_err()
            && self.prefix_field(t, name).is_none()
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
        let body = view.trim().strip_prefix("WHERE(")?.strip_suffix(')')?;
        let (name, cond) = body.split_once('=')?;
        (name.contains(['(', ')'])
            && !name.contains([',', '=', '\'', '"'])
            && keyword(cond) == Some("FILTER")
            && filter_value(cond.trim()).is_some_and(measured_value)
            && self.unknown_name(t, name.trim()))
        .then(|| Measured::ReadAs(String::new()))
    }
}

/// The field named exactly `name`, as the cells write it (`Customer No.`, `Code`): no `Field<n>`, no other case, no caption.
fn own_field(t: &TableDef, name: &str) -> Option<usize> {
    t.fields.iter().position(|f| f.name == name)
}

/// Every name of the SORTING `inner` is a field's own name.
fn own_fields(t: &TableDef, inner: &str) -> bool {
    inner.split(',').all(|n| own_field(t, n.trim()).is_some())
}

/// `inner` is one condition `<field's own name>=FILTER(<measured value>)`.
fn one_own_filter(t: &TableDef, inner: &str) -> bool {
    let [item] = split_top(inner, ',')[..] else {
        return false;
    };
    item.split_once('=').is_some_and(|(name, cond)| {
        own_field(t, name.trim()).is_some()
            && keyword(cond) == Some("FILTER")
            && filter_value(cond.trim()).is_some_and(measured_value)
    })
}

/// A value of the form the cells write (`C1`, `X1`, `X`): ASCII letters and digits, not a keyword.
fn measured_value(value: &str) -> bool {
    !value.is_empty()
        && value.bytes().all(|b| b.is_ascii_alphanumeric())
        && !["CONST", "FILTER"].iter().any(|k| value.eq_ignore_ascii_case(k))
}

/// The value of a condition with no keyword: `cond`, or for a name with one `(` and no `)` (`NFILTER(o.` of
/// `WHERE(NFILTER(o.=X1))`) `cond` without the `)` that closes it.
fn unkeyed_value<'a>(name: &str, cond: &'a str) -> &'a str {
    match (name.matches('(').count(), name.contains(')')) {
        (1, false) => cond.strip_suffix(')').unwrap_or(""),
        _ => cond,
    }
}

/// The word before the `(` of a condition, when it is `FILTER` or `FILTERS` as the cells write it (upper case).
fn keyword(cond: &str) -> Option<&'static str> {
    let (word, _) = cond.trim().split_once('(')?;
    ["FILTER", "FILTERS"].into_iter().find(|w| word.trim() == *w)
}

/// The value of a condition `WORD(value)` that ends at its closing parenthesis, with no parenthesis inside.
fn filter_value(cond: &str) -> Option<&str> {
    let (_, rest) = cond.split_once('(')?;
    let value = rest.strip_suffix(')')?;
    (!value.contains(['(', ')'])).then_some(value)
}

/// The field name of `WHERE Customer No.=FILTER`, the word `views::view_parts_as_written` reads of
/// `WHERE Customer No.=FILTER(C1)`: `WHERE`, a blank, then a condition up to its keyword, as the cell writes them.
fn where_without_parenthesis(word: &str) -> Option<&str> {
    let (name, keyword) = word.strip_prefix("WHERE ")?.split_once('=')?;
    (keyword == "FILTER").then_some(name.trim())
}

#[cfg(test)]
mod tests {
    use super::{filter_value, keyword, measured_value, unkeyed_value, where_without_parenthesis};

    #[test]
    fn the_measured_keywords_and_values_read_as_the_cells_write_them() {
        assert_eq!(keyword("FILTER(C1)"), Some("FILTER"));
        assert_eq!(keyword("filter(C1)"), None);
        assert_eq!(keyword("FILTERS(C1)"), Some("FILTERS"));
        assert!(measured_value("C1") && measured_value("X"));
        assert!(
            !measured_value("") && !measured_value("'C1'") && !measured_value("C1..C3") && !measured_value("CONST")
        );
        assert_eq!(keyword("CONST(C1)"), None);
        assert_eq!(keyword("C1"), None);
        assert_eq!(unkeyed_value("NFILTER(o.", "X1)"), "X1");
        assert_eq!(unkeyed_value("NoSuchField", "X1"), "X1");
        assert_eq!(unkeyed_value("NFILTER(o.", "X1"), "");
        assert_eq!(filter_value("FILTER()"), Some(""));
        assert_eq!(filter_value("FILTER(X))"), None);
        assert_eq!(
            where_without_parenthesis("WHERE Customer No.=FILTER"),
            Some("Customer No.")
        );
        assert_eq!(where_without_parenthesis("where Customer No.=filter"), None);
        assert_eq!(where_without_parenthesis("WHERES"), None);
    }
}
