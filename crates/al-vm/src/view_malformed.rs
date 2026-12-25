//! A view given to `Record.SetView` or `RecordRef.SetView` that the view reader (`views::set_view_in`) refuses or reads otherwise
//! than BC. Pinned by corpus:"LT SetView Malformed", corpus:"LT SVR RecordRef", corpus:"LT SVR RecordRef Temp",
//! corpus:"LT SVR Temp Record", corpus:"LT SVR Value Forms Record", corpus:"LT SVR Caption Record", corpus:"LT SVR Multi Record" and
//! corpus:"LT SVR Multi RecordRef"; the same error caught by a TryFunction whose result is used and by a guarded Codeunit.Run by
//! corpus:"LT SVR Try Record", corpus:"LT SVR Try Temp Record", corpus:"LT SVR Try RecordRef", corpus:"LT SVR Run Record" and
//! corpus:"LT SVR Run RecordRef".
//!
//! Every cell agrees with one grammar: BC reads the name of a condition up to `=`, then `FILTER(` or `CONST(`, the value up to
//! its closing parenthesis, then `,` or the `)` that ends the WHERE. A view that does not read so raises
//! `Invalid expression of type: table view.` and the record keeps its view; a condition on a name of no field is dropped.
//! The grammar itself is not served, only the shapes of the cells, each for the receivers it was measured on ([`Receivers`]).
//! A view is served only as the cells write it: one blank between two parts and none beside a parenthesis, a comma or `=`, the
//! keywords in upper case, a field by its own name where the shape does not say otherwise. The fields are plain ones the table
//! itself declares (`own_field`): no cell has a field of a table extension, a FlowField, a FlowFilter or a system field.
//!
//! A Record of a table in the database also has the other spellings and kinds of field of assumption
//! `set-view-malformed-spelling` ([`Shapes::wide`]), in the same shapes with at most two conditions.
//!
//! BC writes the error in the session's language, and the pinned cells have only the English text: in another language a view
//! raises it without a text, and reading the text is refused.
//!
//! Every other view goes to the reader, `views::set_view`, except one whose only condition has a name the reader would drop
//! and BC does not (`refuse_a_name_the_reader_would_drop`): refused. Every other caller of the reader
//! (FilterPageBuilder.SetView, reports, XMLports, page properties) does not come through here.

use crate::Session;
use crate::view_unknown::{droppable_unknown, field_number};
use crate::views::{invalid_view, split_top, view_parts, view_parts_as_written};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::native::{Signal, unpinned_text_error, unsupported};
use al_builtins::value::{RecordState, RtType};
use al_data::TableDef;
use std::cell::RefCell;
use std::rc::Rc;

/// What a measured view does instead of the view reader's answer.
#[derive(Debug, PartialEq, Eq)]
enum Measured {
    /// BC raises the invalid view error.
    Invalid,
    /// BC sets the view the reader reads from this text.
    ReadAs(String),
    /// BC sets `FILTER()` on this Code field and nothing else: the filter GetView and GetFilters write as `==`, which keeps
    /// every row.
    EmptyCodeFilter(usize),
}

/// The method SetView is called on.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum ViewOf {
    Record,
    RecordRef,
}

/// The receivers the cells of a shape have.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Receivers {
    /// A Record of a table in the database.
    DatabaseRecord,
    /// Every receiver but [`Receivers::DatabaseRecord`]: a temporary Record, a RecordRef and a temporary RecordRef.
    AllButDatabaseRecord,
    /// A Record and a RecordRef of a table in the database.
    Database,
    /// A Record and a RecordRef, in the database and temporary.
    Every,
}

impl Receivers {
    fn include(self, of: ViewOf, temporary: bool) -> bool {
        let database_record = of == ViewOf::Record && !temporary;
        match self {
            Receivers::DatabaseRecord => database_record,
            Receivers::AllButDatabaseRecord => !database_record,
            Receivers::Database => !temporary,
            Receivers::Every => true,
        }
    }
}

/// A measured shape and the receivers it was measured on.
type Shape = (Measured, Receivers);

/// One condition of a WHERE of three or four, as the cells write it.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Listed {
    /// `<field>=FILTER(value)` that the view reader reads.
    Reads,
    /// A FILTER or CONST condition on a name of no field.
    Dropped { is_const: bool },
    /// `<field>=value` without a keyword.
    NoKeyword,
    /// `=FILTER(value)`.
    NoName,
}

impl Session {
    /// `Record.SetView` and `RecordRef.SetView`: a measured view of the module comment as BC reads it, every other one by
    /// `set_view`.
    pub(crate) fn set_view_of(
        &mut self,
        of: ViewOf,
        rec: &Rc<RefCell<RecordState>>,
        t: &TableDef,
        view: &str,
    ) -> Result<(), Signal> {
        let temporary = rec.borrow().temporary;
        let measured = self
            .measured_view(t, view, of, temporary)
            // No cell raises the error inside a TestPage operation or a report merger subscriber that a used TryFunction
            // called: the reader's answer stays.
            .filter(|m| *m != Measured::Invalid || !self.used_try_set_aside());
        match measured {
            None => {
                self.refuse_a_name_the_reader_would_drop(t, view)?;
                self.set_view(rec, t, view)
            }
            // BC writes the sentence in the session's language; the pinned cells have the English one. The error is raised, and
            // only a read of its text is refused.
            Some(Measured::Invalid) if self.global_language() != LANGUAGE_OF_THE_CELLS => {
                Err(Signal::Error(Box::new(unpinned_text_error(
                    "DB:Ok",
                    "SetView with a malformed view in a session language other than English",
                ))))
            }
            Some(Measured::Invalid) => Err(invalid_view(view)),
            Some(Measured::ReadAs(read)) => self.set_view(rec, t, &read),
            Some(Measured::EmptyCodeFilter(field)) => {
                self.set_view(rec, t, "")?;
                let mut r = rec.borrow_mut();
                let group = r.filter_group;
                r.filters.push(FieldFilter {
                    equal_ends: None,
                    lang: al_builtins::filter::filter_language(),
                    field,
                    expr: FilterExpr::EmptyViewValue,
                    group,
                });
                Ok(())
            }
        }
    }

    /// The reader drops the one condition of a WHERE when its name is no field's name. BC does not drop one without a name
    /// (corpus:"LT SetView Malformed"/SetView_EmptyFieldName) or one whose name begins a field's name
    /// (SetView_UnknownFieldPrefixOfReal): refused where no cell shows what it does instead.
    fn refuse_a_name_the_reader_would_drop(&self, t: &TableDef, view: &str) -> Result<(), Signal> {
        for (_, inner) in view_parts(view)
            .unwrap_or_default()
            .iter()
            .filter(|(w, _)| w == "WHERE")
        {
            let [item] = split_top(inner, ',')[..] else { continue };
            let Some((name, cond)) = item.split_once('=') else {
                continue;
            };
            let name = name.trim();
            if droppable_unknown(name, cond) && self.view_field(t, name).is_err() && self.begins_a_field(t, name) {
                return unsupported(format!(
                    "SetView with a condition on the name `{name}`, which BC does not drop"
                ));
            }
        }
        Ok(())
    }

    /// The measured shape `view` has on table `t`, or `None` (the reader's answer).
    fn measured_view(&self, t: &TableDef, view: &str, of: ViewOf, temporary: bool) -> Option<Measured> {
        let cells = Shapes {
            session: self,
            t,
            wide: false,
        };
        if let Some((measured, receivers)) = cells.view(view)
            && receivers.include(of, temporary)
        {
            return Some(measured);
        }
        if of != ViewOf::Record || temporary {
            return None;
        }
        let wide = Shapes {
            session: self,
            t,
            wide: true,
        };
        let (measured, _) = wide.view(&without_blanks_beside_signs(view))?;
        assume(Assumption::SetViewMalformedSpelling);
        Some(measured)
    }

    /// `name` is empty or, in any case, the start of a field's name or caption, or of `timestamp`, the column every table has
    /// and the runner does not model, or a field's number alone, or `$systemId`. BC reads `Customer` as `Customer No.`
    /// (corpus:"LT SetView Malformed"/SetView_UnknownFieldPrefixOfReal); no pinned cell shows which other starts it reads.
    fn begins_a_field(&self, t: &TableDef, name: &str) -> bool {
        let name = name.to_lowercase();
        let begins = |text: &str| text.to_lowercase().starts_with(&name);
        begins("timestamp")
            || (0..t.fields.len()).any(|p| begins(&t.fields[p].name) || begins(&self.field_caption(t, p)))
            || name == "$systemid"
            || t.fields.iter().any(|f| f.id.to_string() == name)
    }
}

/// The classifier of views on table `t`.
struct Shapes<'a> {
    session: &'a Session,
    t: &'a TableDef,
    /// `false`: names, fields and values only as the cells of the pinned corpus write them. `true`: also the spellings and
    /// kinds of field of assumption `set-view-malformed-spelling`, in a view of at most two conditions.
    wide: bool,
}

impl Shapes<'_> {
    /// The measured shape of `view`.
    fn view(&self, view: &str) -> Option<Shape> {
        // corpus:"LT SetView Malformed"/SetView_EmptyWhereWithSpace, corpus:"LT SVR RecordRef"/SetView_EmptyWhereSpace.
        if view == "WHERE( )" {
            return Some((Measured::Invalid, Receivers::Every));
        }
        let Some(parts) = view_parts_as_written(view) else {
            return self.name_with_parenthesis(view);
        };
        let as_written: Vec<String> = parts.iter().map(|(word, inner)| format!("{word}({inner})")).collect();
        if as_written.join(" ") != view {
            return None;
        }
        let every = |m| Some((m, Receivers::Every));
        match parts.as_slice() {
            [("WHERE" | "where", "")] => every(Measured::Invalid),
            [("SORTING", key), ("WHERE", "")] if self.own_fields(key) => every(Measured::Invalid),
            [("VERSION", "1"), ("SORTING", key), ("WHERE", "")] if self.own_fields(key) => {
                Some((Measured::Invalid, Receivers::DatabaseRecord))
            }
            [("WHERE", inner)] => match split_top(inner, ',').as_slice() {
                [item] => self.one_condition(item),
                [first, second] => self.two_conditions(first, second),
                items if !self.wide => self.listed_conditions("", items),
                _ => None,
            },
            // corpus:"LT SVR Multi Record"/SetView_UnknownMiddleSortingUnknown (a name of no field) and
            // SetView_UnknownMiddleSorting (VERSION and a field).
            [("SORTING", key), ("WHERE", inner)]
                if !self.wide && (self.own_field(key).is_some() || self.plain_unknown(key)) =>
            {
                self.dropped_after(&format!("SORTING({key})"), inner)
            }
            [("VERSION", "1"), ("SORTING", key), ("WHERE", inner)] if !self.wide && self.own_field(key).is_some() => {
                self.dropped_after(&format!("VERSION(1) SORTING({key})"), inner)
            }
            [("WHERES", inner)] if self.reads(inner, plain_value) || (self.wide && self.own_filter(inner)) => {
                every(Measured::Invalid)
            }
            [("SORTIN", key), ("WHERE", inner)] if self.own_field(key).is_some() && self.reads(inner, plain_value) => {
                Some((Measured::Invalid, Receivers::DatabaseRecord))
            }
            [(")WHERE", inner)] if self.reads(inner, plain_value) => {
                Some((Measured::Invalid, Receivers::AllButDatabaseRecord))
            }
            [("=FILTER", value)] if plain_value(value) => Some((Measured::Invalid, Receivers::AllButDatabaseRecord)),
            [("FILTERS", "")] => every(Measured::Invalid),
            // `WHERE Customer No.=FILTER(C1)`: the reader takes the text up to the parenthesis as one word.
            [(word, value)]
                if plain_value(value)
                    && (word.strip_prefix("WHERE "))
                        .and_then(|w| w.strip_suffix("=FILTER"))
                        .is_some_and(|name| self.own_field(name).is_some()) =>
            {
                Some((Measured::Invalid, Receivers::DatabaseRecord))
            }
            _ => None,
        }
    }

    /// The shape of a view that is one WHERE with the one condition `item`.
    fn one_condition(&self, item: &str) -> Option<Shape> {
        let database_record = |m| Some((m, Receivers::DatabaseRecord));
        let every = |m| Some((m, Receivers::Every));
        let Some((name, cond)) = item.split_once('=') else {
            // `WHERE(Customer No.)`.
            return self.own_field(item).and_then(|_| database_record(Measured::Invalid));
        };
        let own = self.own_field(name);
        if let Some(pos) = own {
            match cond {
                "" => return database_record(Measured::Invalid),
                "FILTERS()" => return every(Measured::Invalid),
                "FILTER()" if matches!(self.t.fields[pos].ty, RtType::Code(_)) => {
                    return database_record(Measured::EmptyCodeFilter(pos));
                }
                _ if value_of(cond, "FILTERS").is_some_and(plain_value) => return database_record(Measured::Invalid),
                _ if value_of(cond, "NFILTER").is_some_and(plain_value) => {
                    return Some((Measured::Invalid, Receivers::AllButDatabaseRecord));
                }
                _ if self.type_without_keyword(pos) && quoted_or_range(cond) => return every(Measured::Invalid),
                _ => {}
            }
        }
        if name.is_empty() {
            // `WHERE(=FILTER(X))`, `WHERE(=FILTER())`, `WHERE(=CONST(C1))`.
            return (cond == "FILTER()"
                || value_of(cond, "FILTER").is_some_and(plain_value)
                || value_of(cond, "CONST").is_some_and(plain_value))
            .then_some((Measured::Invalid, Receivers::Every));
        }
        // `0` and `1` are the numeric keywords (`Field2=1(C1)`).
        let value = unkeyed_value(name, cond);
        if self.name_without_keyword(name) && plain_value(value) && (self.wide || !matches!(value, "0" | "1")) {
            return every(Measured::Invalid);
        }
        // `WHERE(Customer=FILTER(C1))`: BC reads the start of a field name, up to a blank, as that field.
        if value_of(cond, "FILTER").is_some_and(plain_value) && self.session.view_field(self.t, name).is_err() {
            let pos = prefix_field(self.t, name).filter(|&p| self.own_field(&self.t.fields[p].name).is_some())?;
            return database_record(Measured::ReadAs(format!("WHERE({}={cond})", self.t.fields[pos].name)));
        }
        None
    }

    /// A WHERE of two conditions where BC drops one: `<own field>=FILTER(value)` and, in either order, `Field<n>` of no field
    /// with `FILTER(value)` or `FILTER()` (corpus:"LT SVR Value Forms Record"/SetView_UnknownThenValid, SetView_ValidThenUnknown,
    /// SetView_UnknownEmptyThenValid: the empty value stands first), or a plain name of no field with `FILTER(value)`
    /// (corpus:"LT SetView Malformed"/SetView_UnknownFieldAfterValid).
    fn two_conditions(&self, first: &str, second: &str) -> Option<Shape> {
        // `WHERE(a b,c)`: no comma between the first two of three conditions (corpus:"LT SVR Multi Record"/SetView_MissingComma).
        let reads = |item: &str| self.reads(item, listed_value);
        if !self.wide
            && let Some((a, b)) = first.split_once(") ")
            && reads(&format!("{a})"))
            && reads(b)
            && reads(second)
        {
            return Some((Measured::Invalid, Receivers::Database));
        }
        let kept = |item: &str| Measured::ReadAs(format!("WHERE({item})"));
        if self.wide && self.reads(second, plain_value) && self.begins_the_same_field(first, second) {
            return Some((kept(second), Receivers::DatabaseRecord));
        }
        if self.reads(second, plain_value) {
            let empty = first
                .strip_suffix("=FILTER()")
                .is_some_and(|name| self.absent_number(name));
            let receivers = if empty {
                Receivers::Every
            } else {
                self.dropped_of_two(first)?
            };
            return Some((kept(second), receivers));
        }
        self.reads(first, plain_value)
            .then(|| self.dropped_of_two(second))?
            .map(|receivers| (kept(first), receivers))
    }

    /// `first` is a FILTER condition on the start, in any case, of the name or caption of the field `second` names, and no
    /// field before it begins so: BC reads both on that field, so the second one stays.
    fn begins_the_same_field(&self, first: &str, second: &str) -> bool {
        let (Some((start, cond)), Some((name, _))) = (first.split_once('='), second.split_once('=')) else {
            return false;
        };
        let start = start.to_lowercase();
        let begins = |text: &str| text.to_lowercase().starts_with(&start);
        let found = (0..self.t.fields.len())
            .find(|&p| begins(&self.t.fields[p].name) || begins(&self.session.field_caption(self.t, p)));
        !start.is_empty()
            && !begins("timestamp")
            && self.session.view_field(self.t, &start).is_err()
            && found.is_some_and(|p| {
                self.t.fields[p].name == name
                    && value_of(cond, "FILTER").is_some_and(|v| {
                        plain_value(v) && self.session.parse_filter_text(v, &self.t.fields[p].ty).is_ok()
                    })
            })
    }

    /// `item` is `<field's own name>=FILTER(value)`, whether or not the field's type reads the value.
    fn own_filter(&self, item: &str) -> bool {
        item.split_once('=').is_some_and(|(name, cond)| {
            self.own_field(name).is_some() && value_of(cond, "FILTER").is_some_and(plain_value)
        })
    }

    /// The receivers on which `item`, a condition on a name of no field with `FILTER(value)`, was dropped next to one other.
    fn dropped_of_two(&self, item: &str) -> Option<Receivers> {
        let (name, cond) = item.split_once('=')?;
        if !value_of(cond, "FILTER").is_some_and(plain_value) {
            return None;
        }
        match self.absent_number(name) {
            true => Some(Receivers::Every),
            false => self.plain_unknown(name).then_some(Receivers::DatabaseRecord),
        }
    }

    /// The shape of the conditions `inner` after the view parts `before`, where only a dropped FILTER condition in the middle
    /// of three is measured.
    fn dropped_after(&self, before: &str, inner: &str) -> Option<Shape> {
        let items = split_top(inner, ',');
        let middle = |item: &str| self.listed(item) == Some(Listed::Dropped { is_const: false });
        match items.as_slice() {
            [a, b, c] if self.reads(a, listed_value) && middle(b) && self.reads(c, listed_value) => {
                self.listed_conditions(before, &items)
            }
            _ => None,
        }
    }

    /// The shape of a WHERE of three or four conditions `items` after the view parts `before` (corpus:"LT SVR Multi Record",
    /// corpus:"LT SVR Multi RecordRef").
    fn listed_conditions(&self, before: &str, items: &[&str]) -> Option<Shape> {
        use Listed::{Dropped, NoKeyword, NoName, Reads};
        let database = |m| Some((m, Receivers::Database));
        let read_as = |kept: &[&str]| {
            let conditions = match kept {
                [] => String::new(),
                kept => format!("WHERE({})", kept.join(",")),
            };
            database(Measured::ReadAs(format!("{before} {conditions}").trim().to_string()))
        };
        let reads = |item: &str| self.reads(item, listed_value);
        match items {
            // `WHERE(a,b,,c)`: BC reads the name `,c` up to `=`, which names no field.
            [a, b, "", c] if [a, b, c].into_iter().all(|i| reads(i)) => return read_as(&[a, b]),
            // `WHERE(a,b,c,)`.
            [a, b, c, ""] if [a, b, c].into_iter().all(|i| reads(i)) => return database(Measured::Invalid),
            _ => {}
        }
        let listed: Vec<Listed> = items.iter().map(|i| self.listed(i)).collect::<Option<_>>()?;
        match listed.as_slice() {
            // SetView_NoKeywordFirst, SetView_NoKeywordMiddle, SetView_CaptionMiddleNoKeyword, SetView_NoKeywordLast,
            // SetView_EmptyNameMiddle.
            [NoKeyword, Reads, Reads] | [Reads, NoKeyword | NoName, Reads] | [Reads, Reads, NoKeyword] => {
                database(Measured::Invalid)
            }
            // SetView_UnknownMiddleConst.
            [Reads, Dropped { is_const: true }, Reads] => read_as(&[items[0], items[2]]),
            // SetView_UnknownFirst, SetView_UnknownMiddle, SetView_UnknownLast, SetView_UnknownFirstAndLast, SetView_AllUnknown,
            // SetView_FourOneUnknownTwice; the other places repeat these steps.
            [_, _, _] | [_, _, _, _]
                if listed.contains(&Dropped { is_const: false })
                    && listed.iter().all(|l| matches!(l, Reads | Dropped { is_const: false })) =>
            {
                let kept: Vec<&str> = (items.iter().zip(&listed))
                    .filter(|(_, l)| **l == Reads)
                    .map(|(i, _)| *i)
                    .collect();
                read_as(&kept)
            }
            _ => None,
        }
    }

    /// What one condition of a WHERE of three or four is, or `None` for one no cell has.
    fn listed(&self, item: &str) -> Option<Listed> {
        if self.reads(item, listed_value) {
            return Some(Listed::Reads);
        }
        let (name, cond) = item.split_once('=')?;
        let filter = value_of(cond, "FILTER").is_some_and(plain_value);
        let is_const = value_of(cond, "CONST").is_some_and(plain_value);
        if name.is_empty() {
            return filter.then_some(Listed::NoName);
        }
        if (filter || is_const) && self.plain_unknown(name) {
            return Some(Listed::Dropped { is_const });
        }
        (self.own_field(name))
            .or_else(|| self.own_caption(name))
            .is_some_and(|pos| self.type_without_keyword(pos) && plain_value(cond))
            .then_some(Listed::NoKeyword)
    }

    /// `item` is `<field's own name>=FILTER(value)` with a value `form` takes and the field's type reads.
    fn reads(&self, item: &str, form: fn(&str) -> bool) -> bool {
        item.split_once('=').is_some_and(|(name, cond)| {
            self.own_field(name).is_some_and(|pos| {
                value_of(cond, "FILTER")
                    .is_some_and(|v| form(v) && self.session.parse_filter_text(v, &self.t.fields[pos].ty).is_ok())
            })
        })
    }

    /// A name a condition without a keyword was measured with: a field's own name, its caption, its `Field<n>`, a plain name of
    /// no field, and a name of no field with an open parenthesis (`NFILTER(o.`).
    fn name_without_keyword(&self, name: &str) -> bool {
        let numbered = |id| (0..self.t.fields.len()).find(|&p| self.t.fields[p].id == id && self.plain_field(p));
        (self.own_field(name))
            .or_else(|| self.own_caption(name))
            .or_else(|| number_as_written(name).and_then(numbered))
            .is_some_and(|pos| self.type_without_keyword(pos))
            || self.plain_unknown(name)
            || (self.wide && field_number(name).is_none() && self.session.view_field(self.t, name).is_err())
            || (open_parenthesis(name) && self.unknown(name))
    }

    /// The field named exactly `name`, as the cells write it (`Customer No.`, `Code`): letters, digits, blanks and dots, no
    /// `Field<n>`, no other case, no caption. A stored field the table itself declares.
    fn own_field(&self, name: &str) -> Option<usize> {
        let pos = self.t.fields.iter().position(|f| f.name == name)?;
        (self.wide || (spelled_as_the_cells(name) && self.plain_field(pos))).then_some(pos)
    }

    /// The names of the SORTING `inner`: one field's own name, or several with [`Shapes::wide`].
    fn own_fields(&self, inner: &str) -> bool {
        match self.wide {
            true => inner.split(',').all(|n| self.own_field(n).is_some()),
            false => self.own_field(inner).is_some(),
        }
    }

    /// Field `pos` is a stored field the table itself declares, no field of a table extension and no system field.
    fn plain_field(&self, pos: usize) -> bool {
        let field = &self.t.fields[pos];
        let declared_in = (self.session.engine.program.objects[self.t.object as usize]
            .table
            .as_ref())
        .and_then(|s| s.fields.get(pos))
        .and_then(|f| f.declared_in);
        field.stored && field.id < FIRST_SYSTEM_FIELD && declared_in == Some(self.t.object)
    }

    /// The field whose caption is exactly `name`, as GetView writes it. The caption the runner knows is the declared one, so
    /// only in the language of the cells.
    fn own_caption(&self, name: &str) -> Option<usize> {
        (self.in_a_measured_language() && spelled_as_the_cells(name)).then(|| {
            (0..self.t.fields.len()).find(|&p| self.plain_field(p) && self.session.field_caption(self.t, p) == name)
        })?
    }

    /// The session language is one the cells ran in (a translated caption is not known here); any with [`Shapes::wide`].
    fn in_a_measured_language(&self) -> bool {
        self.wide || self.session.global_language() == LANGUAGE_OF_THE_CELLS
    }

    /// `pos` is a field of a type the cells write a value without a keyword for.
    fn type_without_keyword(&self, pos: usize) -> bool {
        self.wide || matches!(self.t.fields[pos].ty, RtType::Code(_) | RtType::Integer)
    }

    /// `Field<n>` of no field (`Field99`).
    fn absent_number(&self, name: &str) -> bool {
        number_as_written(name).is_some_and(|id| id != 0)
            && self.in_a_measured_language()
            && self.session.view_field(self.t, name).is_err()
    }

    /// A name of no field as the cells write it (`NoSuchField`, `No.Such`): no parenthesis and no `Field<n>`.
    fn plain_unknown(&self, name: &str) -> bool {
        (spelled_as_the_cells(name) || (self.wide && name.starts_with(char::is_alphabetic))) && self.unknown(name)
    }

    /// A name of no field that is no `Field<n>`, no user-name system field and not the start of a field's name. A translated
    /// caption is not known here: only in the language of the cells.
    fn unknown(&self, name: &str) -> bool {
        field_number(name).is_none()
            && droppable_unknown(name, "FILTER(X)")
            && self.in_a_measured_language()
            && !self.session.begins_a_field(self.t, name)
    }

    /// One FILTER condition on a name of no field that holds a parenthesis without its pair, which the reader does not read:
    /// BC reads the name up to `=` and drops the condition: `WHERE((Customer No.=FILTER(C1))`
    /// (corpus:"LT SVR RecordRef"/SetView_StrayOpenBefore), `WHERE(NoSuch(o=FILTER(X))` and `WHERE(NoSuch)o=FILTER(X))`
    /// (corpus:"LT SetView Malformed"/SetView_UnknownFieldOpenParen, SetView_UnknownFieldCloseParen).
    fn name_with_parenthesis(&self, view: &str) -> Option<Shape> {
        let (name, cond) = view.strip_prefix("WHERE(")?.strip_suffix(')')?.split_once('=')?;
        if !name.contains(['(', ')'])
            || !(self.wide || spelled_as_the_cells(&name.replace(['(', ')'], "")))
            || !value_of(cond, "FILTER").is_some_and(plain_value)
            || !self.unknown(name)
        {
            return None;
        }
        let receivers = match name.strip_prefix('(') {
            Some(field) if self.own_field(field).is_some() => Receivers::Every,
            _ => Receivers::DatabaseRecord,
        };
        Some((Measured::ReadAs(String::new()), receivers))
    }
}

/// The system fields every table has start at this number; no cell names one.
const FIRST_SYSTEM_FIELD: u32 = 2_000_000_000;

/// The session language every cell ran in.
const LANGUAGE_OF_THE_CELLS: i32 = 1033;

/// A name of the characters the cells use: letters, digits, single blanks between words, and dots; no digit first.
fn spelled_as_the_cells(name: &str) -> bool {
    name == name.trim()
        && !name.contains("  ")
        && !name.starts_with(|c: char| c.is_ascii_digit())
        && name
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || matches!(b, b' ' | b'.'))
}

/// `view` with one blank between two parts and none at its ends or beside a comma, `=` or a parenthesis of a keyword. A
/// parenthesis of a name (`Unit Cost (LCY)`) keeps its blanks.
fn without_blanks_beside_signs(view: &str) -> String {
    const KEYWORDS: [&str; 8] = [
        "VERSION", "SORTING", "WHERE", "where", "WHERES", "FILTER", "CONST", "FILTERS",
    ];
    let mut out = String::with_capacity(view.len());
    let mut of_keyword = Vec::new();
    let mut after_sign = false;
    for c in view.trim().chars() {
        let sign = match c {
            '(' => {
                let word = out.trim_end().rsplit([' ', '=', ')']).next().unwrap_or("");
                of_keyword.push(KEYWORDS.contains(&word));
                of_keyword.last() == Some(&true)
            }
            ')' => of_keyword.pop().unwrap_or(false),
            ',' | '=' => true,
            _ => false,
        };
        if sign {
            out.truncate(out.trim_end().len());
        } else if after_sign && c == ' ' {
            continue;
        } else if after_sign && c != ')' && out.ends_with(')') {
            out.push(' ');
        }
        out.push(c);
        after_sign = sign;
    }
    out
}

/// The one field whose name starts with `name` and a blank (`Customer` for `Customer No.`), when no other field's name does.
fn prefix_field(t: &TableDef, name: &str) -> Option<usize> {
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

/// The number of a name `Field<n>` written as BC writes it (`Field2`).
fn number_as_written(name: &str) -> Option<u32> {
    let id = field_number(name)?;
    (id < FIRST_SYSTEM_FIELD && name == format!("Field{id}")).then_some(id)
}

/// A name with one `(` and no `)`.
fn open_parenthesis(name: &str) -> bool {
    name.matches('(').count() == 1 && !name.contains(')')
}

/// The value of the condition `<word>(value)`.
fn value_of<'a>(cond: &'a str, word: &str) -> Option<&'a str> {
    cond.strip_prefix(word)?.strip_prefix('(')?.strip_suffix(')')
}

/// A value as most cells write it (`C1`, `X1`, `X`): ASCII letters and digits, not a keyword.
fn plain_value(value: &str) -> bool {
    !value.is_empty()
        && value.bytes().all(|b| b.is_ascii_alphanumeric())
        && !["CONST", "FILTER"].iter().any(|k| value.eq_ignore_ascii_case(k))
}

/// A value of a condition BC reads in a WHERE of three or four: `C1`, `A|B|C` or `>0`.
fn listed_value(value: &str) -> bool {
    value.split('|').all(plain_value) || value.strip_prefix('>').is_some_and(plain_value)
}

/// `'C1'` or `C1..C3`, a value without a keyword (corpus:"LT SVR Value Forms Record"/SetView_ValueQuotedBare,
/// SetView_ValueRangeBare).
fn quoted_or_range(cond: &str) -> bool {
    let quoted = cond.strip_prefix('\'').and_then(|c| c.strip_suffix('\''));
    let range = cond.split_once("..");
    quoted.is_some_and(plain_value) || range.is_some_and(|(from, to)| plain_value(from) && plain_value(to))
}

/// The value of a condition with no keyword: `cond`, or for `NFILTER(o.` of `WHERE(NFILTER(o.=X1))` `cond` without the `)` that
/// closes it.
fn unkeyed_value<'a>(name: &str, cond: &'a str) -> &'a str {
    match open_parenthesis(name) {
        true => cond.strip_suffix(')').unwrap_or(""),
        false => cond,
    }
}

#[cfg(test)]
mod tests {
    use super::{listed_value, number_as_written, plain_value, quoted_or_range, unkeyed_value, value_of};

    #[test]
    fn keywords_values_and_numbers_read_only_as_the_cells_write_them() {
        assert_eq!(value_of("FILTER(C1)", "FILTER"), Some("C1"));
        for other in ["filter(C1)", "FILTER (C1)", "FILTERS(C1)", "FILTER(C1) ", "C1"] {
            assert_eq!(value_of(other, "FILTER"), None, "{other}");
        }
        for (value, plain, listed) in [
            ("C1", true, true),
            ("A|B|C", false, true),
            (">0", false, true),
            ("", false, false),
            ("'C1'", false, false),
            ("C1..C3", false, false),
            ("<>0", false, false),
            ("A|", false, false),
            ("CONST", false, false),
        ] {
            assert_eq!((plain_value(value), listed_value(value)), (plain, listed), "{value}");
        }
        assert!(quoted_or_range("'C1'") && quoted_or_range("C1..C3"));
        assert!(!quoted_or_range("''") && !quoted_or_range("C1..") && !quoted_or_range("'C1"));
        assert_eq!(unkeyed_value("NFILTER(o.", "X1)"), "X1");
        assert_eq!(unkeyed_value("NoSuchField", "X1"), "X1");
        assert_eq!(unkeyed_value("NFILTER(o.", "X1"), "");
        assert_eq!(number_as_written("Field2"), Some(2));
        assert_eq!(number_as_written("field2"), None);
        assert_eq!(number_as_written("Field02"), None);
    }
}
