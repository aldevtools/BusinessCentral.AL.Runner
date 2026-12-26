//! A view given to `Record.SetView` or `RecordRef.SetView`, read by BC's rule where the view reader (`views::set_view_in`) refuses
//! or reads it otherwise. The rule, one walk over the text for any number of conditions:
//!
//! - A view is `WORD(...)` parts of the words VERSION, SORTING, ORDER and WHERE, in any case. Another word raises.
//! - A condition of the WHERE is a name up to `=`, `FILTER` or `CONST` up to `(`, the value up to its closing parenthesis, then
//!   `,` or the `)` that ends the WHERE. Anything else raises `Invalid expression of type: table view.`, also an empty name, and
//!   the record keeps its view.
//! - A condition on a name of no field is dropped. The start of a field's name or caption names the first field in the table
//!   that starts so ([`Session::field_a_view_names`]).
//!
//! The rule raises: corpus:"LT SetView Malformed", corpus:"LT SVR RecordRef", corpus:"LT SVR RecordRef Temp", corpus:"LT SVR Temp Record",
//! corpus:"LT SVR Value Forms Record" and corpus:"LT SVR Caption Record"; lists of conditions: corpus:"LT SVR Multi Record" and
//! corpus:"LT SVR Multi RecordRef"; the error caught by a TryFunction whose result is used and by a guarded Codeunit.Run:
//! corpus:"LT SVR Try Record", corpus:"LT SVR Try Temp Record", corpus:"LT SVR Try RecordRef", corpus:"LT SVR Run Record" and
//! corpus:"LT SVR Run RecordRef".
//!
//! Each step of the walk says on which receivers a pinned cell has it ([`Receivers`]). A view of pinned steps only is answered
//! as pinned; one with another step runs through assumption `set-view-malformed-spelling`.
//!
//! A view the reader reads as BC does goes to the reader ([`Reading::Reader`]). Every other caller of the reader
//! (FilterPageBuilder.SetView, reports, XMLports, page properties) does not come through here.

use crate::Session;
use crate::view_unknown::{droppable_unknown, field_number, user_name_field};
use crate::views::{balanced, invalid_view, split_top, view_parts};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::native::{AlError, Signal, unpinned_text_error, unsupported};
use al_builtins::value::{RecordState, RtType};
use al_data::TableDef;
use std::cell::RefCell;
use std::rc::Rc;

/// The method SetView is called on.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum ViewOf {
    Record,
    RecordRef,
}

/// The receivers the pinned cells of a step have.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Receivers {
    None,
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
            Receivers::None => false,
            Receivers::DatabaseRecord => database_record,
            Receivers::AllButDatabaseRecord => !database_record,
            Receivers::Database => !temporary,
            Receivers::Every => true,
        }
    }
}

/// How a view is read.
#[derive(Debug, PartialEq, Eq)]
enum Reading {
    /// The view reader reads it.
    Reader,
    /// BC raises the invalid view error.
    Raises {
        pinned: bool,
    },
    /// BC reads the view as `text`, and sets `FILTER()` on the fields `empty`: the filter GetView and GetFilters write as `==`,
    /// which keeps every row.
    As {
        text: String,
        empty: Vec<usize>,
        pinned: bool,
    },
    Unknown(String),
}

/// What a name in a view names.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Named {
    /// By its name, its caption or `Field<n>`: what the reader finds.
    Field(usize),
    /// By another form: the start of the name or the caption, a translated caption, the number alone, or `$` and a system
    /// field's name.
    Otherwise(usize),
    /// The column `timestamp`, which the runner does not model.
    Timestamp,
    Nothing,
}

impl Session {
    /// `Record.SetView` and `RecordRef.SetView`.
    pub(crate) fn set_view_of(
        &mut self,
        of: ViewOf,
        rec: &Rc<RefCell<RecordState>>,
        t: &TableDef,
        view: &str,
    ) -> Result<(), Signal> {
        let temporary = rec.borrow().temporary;
        let flag = |pinned: bool| {
            if !pinned {
                assume(Assumption::SetViewMalformedSpelling);
            }
        };
        match self.read_view(t, view, of, temporary) {
            Reading::Reader => self.set_view(rec, t, view),
            // No cell raises the error inside a TestPage operation or a report merger subscriber that a used TryFunction
            // called: the reader's answer stays.
            Reading::Raises { .. } if self.used_try_set_aside() => self.set_view(rec, t, view),
            Reading::Raises { pinned } => {
                flag(pinned);
                Err(self.invalid_view_in_language(view))
            }
            Reading::Unknown(why) => unsupported(why),
            Reading::As { text, empty, pinned } => {
                self.set_view(rec, t, &text)?;
                flag(pinned);
                let mut r = rec.borrow_mut();
                let group = r.filter_group;
                r.filters.extend(empty.into_iter().map(|field| FieldFilter {
                    equal_ends: None,
                    lang: al_builtins::filter::filter_language(),
                    field,
                    expr: FilterExpr::EmptyViewValue,
                    group,
                }));
                Ok(())
            }
        }
    }

    /// BC writes the sentence in the session's language. The pinned cells have the English one and the cells of assumption
    /// `set-view-malformed-spelling` the German one; in another language only reading the text is refused.
    fn invalid_view_in_language(&self, view: &str) -> Signal {
        match self.global_language() {
            1033 => invalid_view(view),
            1031 => {
                assume(Assumption::SetViewMalformedSpelling);
                Signal::Error(Box::new(AlError {
                    message: format!(
                        "Ungültiger Ausdruck folgenden Typs: table view.{}{view}",
                        crate::records::BR
                    ),
                    code: "DB:Ok".into(),
                    ..Default::default()
                }))
            }
            _ => Signal::Error(Box::new(unpinned_text_error(
                "DB:Ok",
                "SetView with a malformed view in a session language other than English and German",
            ))),
        }
    }
}

/// A step of the walk the runner has no pin for on any receiver.
const FLAGGED: Receivers = Receivers::None;

/// One walk over a view of table `t`.
struct Walk<'a> {
    session: &'a Session,
    t: &'a TableDef,
    view: &'a str,
    /// The language of the cells: a translated caption is another step.
    english: bool,
    /// The receivers of the steps read so far.
    steps: Vec<Receivers>,
    /// The conditions read so far, as name and `KEYWORD(value)`.
    items: Vec<(&'a str, &'a str)>,
}

/// The view raises here, and the receivers a pinned cell has for it.
struct Raises(Receivers);

/// The conditions of a WHERE BC keeps, as text for the reader, and the fields it sets `FILTER()` on.
#[derive(Default)]
struct Kept {
    conditions: Vec<(usize, String)>,
    empty: Vec<usize>,
    /// The reader does not find the same in the text as written.
    rewritten: bool,
    unknown: Option<String>,
}

impl Session {
    /// How `view` is read on table `t`.
    fn read_view(&self, t: &TableDef, view: &str, of: ViewOf, temporary: bool) -> Reading {
        let mut walk = Walk {
            session: self,
            t,
            view,
            english: self.global_language() == LANGUAGE_OF_THE_CELLS,
            steps: Vec::new(),
            items: Vec::new(),
        };
        let read = walk.parts();
        let pinned = walk.steps.iter().all(|r| r.include(of, temporary));
        match read {
            // The reader raises for a view whose parentheses do not pair (corpus:"LT SetView Malformed"/SetView_MissingCloseParen).
            Err(Raises(receivers)) => Reading::Raises {
                pinned: view_parts(view).is_none() || (pinned && receivers.include(of, temporary)),
            },
            Ok((_, Kept { unknown: Some(why), .. })) => Reading::Unknown(why),
            Ok((_, Kept { rewritten: false, .. })) if walk.as_the_reader() => Reading::Reader,
            Ok((text, kept)) => Reading::As {
                text,
                empty: kept.empty,
                pinned,
            },
        }
    }

    /// The field a name in a view names. BC looks for the name of a field, `Field<n>`, the number alone, `$` and the name of a
    /// system field, a caption, and then for the first field in the order of the table whose name or caption starts with the
    /// name, all in any case. The one place that knows this order.
    fn field_a_view_names(&self, t: &TableDef, name: &str) -> Named {
        let reader = self.view_field(t, name).ok();
        let name = name.trim_matches('"').to_lowercase();
        let fields = 0..t.fields.len();
        let captions = |p: usize| self.captions_a_view_reads(t, p);
        let by_name = |wanted: &str| fields.clone().find(|&p| t.fields[p].name.to_lowercase() == wanted);
        let by_number = |id: u32| fields.clone().find(|&p| t.fields[p].id == id);
        let found = if let Some(p) = by_name(&name) {
            Some(p)
        } else if name == TIMESTAMP {
            return Named::Timestamp;
        } else if let Some(id) = field_number(&name).or_else(|| name.parse().ok()) {
            if id == 0 {
                return Named::Timestamp;
            }
            by_number(id)
        } else if let Some(system) = name.strip_prefix('$') {
            by_name(system).filter(|&p| t.fields[p].id >= FIRST_SYSTEM_FIELD)
        } else {
            let exact = fields.clone().find(|&p| captions(p).to_lowercase() == name);
            let begins = |text: &str| text.to_lowercase().starts_with(&name);
            let start = || {
                fields
                    .clone()
                    .find(|&p| begins(&t.fields[p].name) || begins(&captions(p)))
            };
            match exact.or_else(start) {
                None if TIMESTAMP.starts_with(&name) => return Named::Timestamp,
                found => found,
            }
        };
        match found {
            Some(p) if reader == Some(p) => Named::Field(p),
            Some(p) => Named::Otherwise(p),
            None => Named::Nothing,
        }
    }

    /// The caption of field `pos` in the language in force, as a view reads it: the translated one where the app has it.
    fn captions_a_view_reads(&self, t: &TableDef, pos: usize) -> String {
        match self.field_caption_translation(t, pos, true) {
            Ok(Some(translated)) => translated,
            _ => self.field_caption(t, pos),
        }
    }
}

impl<'a> Walk<'a> {
    /// The parts of the view as text for the reader, and what its conditions keep.
    fn parts(&mut self) -> Result<(String, Kept), Raises> {
        let mut kept = Kept::default();
        let mut text = Vec::new();
        let mut rest = self.view.trim_start();
        self.step(rest.len() == self.view.len(), Receivers::Every);
        while !rest.is_empty() {
            let Some(open) = rest.find('(') else {
                return Err(Raises(FLAGGED));
            };
            let word = &rest[..open];
            let upper = word.trim().to_ascii_uppercase();
            let after = match upper.as_str() {
                "WHERE" => {
                    self.step(matches!(word, "WHERE" | "where"), Receivers::Every);
                    let from = kept.conditions.len();
                    let after = self.conditions(&rest[open + 1..], &mut kept)?;
                    let conditions: Vec<&str> = kept.conditions[from..].iter().map(|(_, c)| c.as_str()).collect();
                    if !conditions.is_empty() {
                        text.push(format!("WHERE({})", conditions.join(",")));
                    }
                    after
                }
                "VERSION" | "SORTING" | "ORDER" => {
                    let (inner, after) = balanced(&rest[open..]).ok_or(Raises(FLAGGED))?;
                    // corpus:"LT SetView Sorting NonKey"/SetView_SortingWithFieldNumbersAndErrors `empty_sorting`.
                    if upper == "SORTING" && inner.trim().is_empty() {
                        return Err(Raises(Receivers::Every));
                    }
                    self.steps.push(self.head(word, inner));
                    text.push(format!("{upper}({inner})"));
                    after
                }
                _ => return Err(Raises(self.other_word(rest, open))),
            };
            rest = after.trim_start();
            self.step(rest.is_empty() || rest.len() + 1 == after.len(), Receivers::Every);
        }
        Ok((text.join(" "), kept))
    }

    /// A step pinned on `receivers` in the spelling of the cells, which this one has or has not.
    fn step(&mut self, as_the_cells: bool, receivers: Receivers) {
        self.steps.push(if as_the_cells { receivers } else { FLAGGED });
    }

    /// A part before the WHERE: `SORTING(<field>)` (corpus:"LT SetView Malformed"/SetView_EmptyWhereAfterSorting), `VERSION(1)` and
    /// `SORTING(<name of no field>)` (corpus:"LT SVR Multi Record"/SetView_UnknownMiddleSorting, SetView_UnknownMiddleSortingUnknown).
    fn head(&self, word: &str, inner: &str) -> Receivers {
        match word {
            "SORTING" if self.own_field(inner).is_some() => Receivers::Every,
            "SORTING" if self.plain_unknown(inner) => Receivers::Database,
            "VERSION" if inner == "1" => Receivers::Database,
            _ => FLAGGED,
        }
    }

    /// The receivers of a view that stops at a word BC does not know: the text up to the `(` at `open`.
    fn other_word(&self, rest: &str, open: usize) -> Receivers {
        let Some((inner, "")) = balanced(&rest[open..]) else {
            // `SORTIN(Code) WHERE(Customer No.=FILTER(C1))`.
            return match rest.strip_prefix("SORTIN(").and_then(|r| r.split_once(") WHERE(")) {
                Some((key, item))
                    if self.own_field(key).is_some() && item.strip_suffix(')').is_some_and(|i| self.own_filter(i)) =>
                {
                    Receivers::DatabaseRecord
                }
                _ => FLAGGED,
            };
        };
        match &rest[..open] {
            "WHERES" if self.own_filter(inner) => Receivers::Every,
            "FILTERS" if inner.is_empty() => Receivers::Every,
            ")WHERE" if self.own_filter(inner) => Receivers::AllButDatabaseRecord,
            "=FILTER" if plain_value(inner) => Receivers::AllButDatabaseRecord,
            // `WHERE Customer No.=FILTER(C1)`.
            word if plain_value(inner)
                && (word.strip_prefix("WHERE "))
                    .and_then(|w| w.strip_suffix("=FILTER"))
                    .is_some_and(|name| self.own_field(name).is_some()) =>
            {
                Receivers::DatabaseRecord
            }
            _ => FLAGGED,
        }
    }

    /// The conditions of a WHERE from after its `(`; the text after its `)`.
    fn conditions(&mut self, inner: &'a str, kept: &mut Kept) -> Result<&'a str, Raises> {
        let mut rest = inner;
        loop {
            let (name, after) = rest.split_once('=').ok_or_else(|| Raises(self.no_operator(rest)))?;
            let open = after.find('(').ok_or_else(|| Raises(self.no_keyword(name, after)))?;
            let written = &after[..open];
            let keyword = written.trim().to_ascii_uppercase();
            if !matches!(keyword.as_str(), "FILTER" | "CONST" | "0" | "1") {
                return Err(Raises(self.no_keyword(name, after)));
            }
            let (value, tail) = balanced(&after[open..]).ok_or(Raises(FLAGGED))?;
            if name.trim().trim_matches('"').is_empty() {
                let cell = matches!((written, value), ("FILTER", ""))
                    || (matches!(written, "FILTER" | "CONST") && plain_value(value));
                return Err(Raises(if cell && name.is_empty() {
                    Receivers::Every
                } else {
                    FLAGGED
                }));
            }
            let cond = after[..after.len() - tail.len()].trim();
            self.items.push((name.trim(), cond));
            self.condition(name, cond, written, value, kept);
            rest = tail.trim_start();
            let blanks = tail.len() - rest.len();
            self.step(blanks == 0, Receivers::Every);
            if let Some(after) = rest.strip_prefix(')') {
                return Ok(after);
            }
            // `WHERE(a b,c)` (corpus:"LT SVR Multi Record"/SetView_MissingComma).
            let Some(next) = rest.strip_prefix(',') else {
                self.steps.pop();
                let cell = blanks == 1 && rest.split_once('=').is_some_and(|(n, _)| self.own_field(n).is_some());
                return Err(Raises(if cell { Receivers::Database } else { FLAGGED }));
            };
            rest = next;
        }
    }

    /// One condition: kept on the field its name names, or dropped.
    fn condition(&mut self, written_name: &str, cond: &str, written: &str, value: &str, kept: &mut Kept) {
        let name = written_name.trim();
        let filter = matches!(written.trim().to_ascii_uppercase().as_str(), "FILTER" | "1");
        let pos = match self.session.field_a_view_names(self.t, name) {
            Named::Timestamp => {
                kept.unknown.get_or_insert(format!(
                    "SetView with a condition on the name `{name}`, the column timestamp"
                ));
                return;
            }
            Named::Nothing if user_name_field(name) => {
                kept.unknown.get_or_insert(format!(
                    "a view condition on the user-name system FlowField `{name}` (filters on it are not supported yet)"
                ));
                return;
            }
            Named::Nothing => {
                self.steps.push(self.dropped(written_name, written, value));
                // The reader drops a condition that is the only one.
                kept.rewritten |= !(droppable_unknown(name, cond) && self.items.len() == 1);
                return;
            }
            Named::Field(pos) => {
                self.steps.push(self.own_condition(written_name, written, value));
                pos
            }
            Named::Otherwise(pos) => {
                self.steps.push(self.start_of_a_name(written_name, pos, written, value));
                kept.rewritten = true;
                pos
            }
        };
        if value.trim().is_empty() && filter && !empty_filter_is_read(&self.t.fields[pos].ty) {
            if kept.conditions.iter().any(|(p, _)| *p == pos) {
                kept.unknown
                    .get_or_insert(format!("SetView with two conditions on `{name}`, one of them FILTER()"));
            }
            // corpus:"LT SVR Value Forms Record"/SetView_ValueEmptyFilter.
            self.steps.pop();
            let cell = matches!(self.t.fields[pos].ty, RtType::Code(_)) && self.own_field(written_name).is_some();
            self.step(
                cell && written == "FILTER" && value.is_empty(),
                Receivers::DatabaseRecord,
            );
            kept.empty.push(pos);
            kept.rewritten = true;
            return;
        }
        if kept.empty.contains(&pos) {
            kept.unknown
                .get_or_insert(format!("SetView with two conditions on `{name}`, one of them FILTER()"));
        }
        kept.conditions
            .push((pos, format!("Field{}={cond}", self.t.fields[pos].id)));
    }

    /// The view reader splits the view into the same conditions. It does not where a name holds a comma or a parenthesis.
    fn as_the_reader(&self) -> bool {
        let parts = view_parts(self.view).unwrap_or_default();
        let items: Vec<(&str, &str)> = (parts.iter())
            .filter(|(word, _)| word == "WHERE")
            .flat_map(|(_, inner)| split_top(inner, ','))
            .filter_map(|item| item.split_once('='))
            .map(|(name, cond)| (name.trim(), cond.trim()))
            .collect();
        items == self.items
    }

    /// The text after `(` or `,` has no `=`: `WHERE()`, `WHERE( )` (corpus:"LT SetView Malformed"/SetView_EmptyWhereWithSpace), a
    /// comma before the `)` (corpus:"LT SVR Multi Record"/SetView_TrailingComma) and `WHERE(Customer No.)`.
    fn no_operator(&self, rest: &str) -> Receivers {
        match rest {
            ")" if self.items.is_empty() => Receivers::Every,
            ")" => Receivers::Database,
            " )" if self.items.is_empty() => Receivers::Every,
            _ => match rest.strip_suffix(')').and_then(|name| self.own_field(name)) {
                Some(_) => Receivers::DatabaseRecord,
                None => FLAGGED,
            },
        }
    }

    /// A condition without the keyword FILTER or CONST: `Customer No.=C1`, `Customer No.=NFILTER(C1)`, `Customer No.=`.
    fn no_keyword(&self, name: &str, after: &str) -> Receivers {
        let end = after.find([',', ')']).unwrap_or(after.len());
        let cond = &after[..end];
        if self.own_field(name).is_some() {
            match cond.split_once('(') {
                None if cond.is_empty() => return Receivers::DatabaseRecord,
                None if quoted_or_range(cond) => return Receivers::Every,
                Some(("FILTERS", "")) => return Receivers::Every,
                Some(("FILTERS", value)) if plain_value(value) => return Receivers::DatabaseRecord,
                Some(("NFILTER", value)) if plain_value(value) => return Receivers::AllButDatabaseRecord,
                _ => {}
            }
        }
        // `0` and `1` are the numeric keywords (`Field2=1(C1)`).
        match self.name_without_keyword(name) && plain_value(cond) && !matches!(cond, "0" | "1") {
            true => Receivers::Every,
            false => FLAGGED,
        }
    }

    /// `<field>=FILTER(value)`: the conditions beside a dropped one.
    fn own_condition(&self, name: &str, written: &str, value: &str) -> Receivers {
        let reads = |pos: usize| self.session.parse_filter_text(value, &self.t.fields[pos].ty).is_ok();
        let cell = written == "FILTER" && listed_value(value) && self.own_field(name).is_some_and(reads);
        if cell { Receivers::Every } else { FLAGGED }
    }

    /// A condition on a name of no field: `Field99=FILTER(X)` and `Field99=FILTER()` (corpus:"LT SVR Value Forms Record"/SetView_UnknownThenValid,
    /// SetView_UnknownEmptyThenValid, corpus:"LT SVR RecordRef" and corpus:"LT SVR Temp Record"), `NoSuchField=FILTER(X)` and
    /// `NoSuchField=CONST(X)` (corpus:"LT SVR Multi Record", corpus:"LT SVR Multi RecordRef"), `,Region=FILTER(N)` after a comma
    /// (SetView_DoubleComma), and a name with a parenthesis without its pair: `(Customer No.=FILTER(C1)`
    /// (corpus:"LT SVR RecordRef"/SetView_StrayOpenBefore), `NoSuch(o=FILTER(X)` and `NoSuch)o=FILTER(X)`
    /// (corpus:"LT SetView Malformed"/SetView_UnknownFieldOpenParen, SetView_UnknownFieldCloseParen).
    fn dropped(&self, name: &str, written: &str, value: &str) -> Receivers {
        if !self.english {
            return FLAGGED;
        }
        let filter = written == "FILTER" && plain_value(value);
        if number_as_written(name).is_some() && (filter || (written == "FILTER" && value.is_empty())) {
            return Receivers::Every;
        }
        if self.plain_unknown(name) && (filter || (written == "CONST" && plain_value(value))) {
            return Receivers::Database;
        }
        if let Some(field) = name.strip_prefix(',')
            && self.own_field(field).is_some()
            && written == "FILTER"
            && listed_value(value)
        {
            return Receivers::Database;
        }
        match name.strip_prefix('(') {
            _ if !filter || !name.contains(['(', ')']) => FLAGGED,
            Some(field) if self.own_field(field).is_some() => Receivers::Every,
            _ if spelled_as_the_cells(&name.replace(['(', ')'], "")) => Receivers::DatabaseRecord,
            _ => FLAGGED,
        }
    }

    /// `Customer=FILTER(C1)`, read as `Customer No.` (corpus:"LT SetView Malformed"/SetView_UnknownFieldPrefixOfReal): the first word
    /// of the name of one field `pos` only.
    fn start_of_a_name(&self, name: &str, pos: usize, written: &str, value: &str) -> Receivers {
        let start = name.to_lowercase();
        let begins = |text: &str| text.to_lowercase().starts_with(&start);
        let others = (0..self.t.fields.len()).any(|p| {
            p != pos && (begins(&self.t.fields[p].name) || begins(&self.session.captions_a_view_reads(self.t, p)))
        });
        let field = &self.t.fields[pos].name;
        let cell = self.english
            && spelled_as_the_cells(name)
            && field.strip_prefix(name).is_some_and(|rest| rest.starts_with(' '))
            && self.own_field(field).is_some()
            && written == "FILTER"
            && plain_value(value)
            && !others;
        if cell { Receivers::DatabaseRecord } else { FLAGGED }
    }

    /// `item` is `<field>=FILTER(value)`.
    fn own_filter(&self, item: &str) -> bool {
        item.split_once('=').is_some_and(|(name, cond)| {
            self.own_field(name).is_some() && value_of(cond, "FILTER").is_some_and(plain_value)
        })
    }

    /// A name a condition without a keyword was measured with: a field's own name, its caption, its `Field<n>`, a plain name of
    /// no field, and a name of no field with an open parenthesis (`NFILTER(o.`).
    fn name_without_keyword(&self, name: &str) -> bool {
        let numbered = |id| (0..self.t.fields.len()).find(|&p| self.t.fields[p].id == id);
        let captioned = || {
            (self.english && spelled_as_the_cells(name))
                .then(|| (0..self.t.fields.len()).find(|&p| self.session.field_caption(self.t, p) == name))
                .flatten()
        };
        self.own_field(name).is_some()
            || (captioned().or_else(|| number_as_written(name).and_then(numbered)))
                .is_some_and(|p| self.field_of_the_cells(p))
            || self.plain_unknown(name)
            || (name.matches('(').count() == 1 && spelled_as_the_cells(&name.replace('(', "")) && self.unknown(name))
    }

    /// The field named exactly `name`, as the cells write it (`Customer No.`, `Code`).
    fn own_field(&self, name: &str) -> Option<usize> {
        let pos = self.t.fields.iter().position(|f| f.name == name)?;
        (spelled_as_the_cells(name) && self.field_of_the_cells(pos)).then_some(pos)
    }

    /// Field `pos` is one of the kind the pinned cells have: a stored Code or Integer field the table itself declares, no field
    /// of a table extension and no system field.
    fn field_of_the_cells(&self, pos: usize) -> bool {
        let field = &self.t.fields[pos];
        let declared_in = (self.session.engine.program.objects[self.t.object as usize]
            .table
            .as_ref())
        .and_then(|s| s.fields.get(pos))
        .and_then(|f| f.declared_in);
        field.stored
            && field.id < FIRST_SYSTEM_FIELD
            && declared_in == Some(self.t.object)
            && matches!(field.ty, RtType::Code(_) | RtType::Integer)
    }

    /// A name of no field as the cells write it (`NoSuchField`, `No.Such`): no parenthesis and no `Field<n>`.
    fn plain_unknown(&self, name: &str) -> bool {
        spelled_as_the_cells(name) && self.unknown(name)
    }

    /// A name of no field that is no `Field<n>`, in the language of the cells.
    fn unknown(&self, name: &str) -> bool {
        self.english && field_number(name).is_none() && self.session.field_a_view_names(self.t, name) == Named::Nothing
    }
}

/// The view reader has the answer for `FILTER()` on a field of type `ty` (`view_empty`).
fn empty_filter_is_read(ty: &RtType) -> bool {
    crate::view_empty::empty_filter_keeps_every_row("FILTER", ty)
}

/// The system fields every table has start at this number.
const FIRST_SYSTEM_FIELD: u32 = 2_000_000_000;

/// The column every table has, which the runner does not model.
const TIMESTAMP: &str = "timestamp";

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

/// The number of a name `Field<n>` written as BC writes it (`Field2`).
fn number_as_written(name: &str) -> Option<u32> {
    let id = field_number(name)?;
    (id < FIRST_SYSTEM_FIELD && name == format!("Field{id}")).then_some(id)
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

#[cfg(test)]
mod tests {
    use super::{listed_value, number_as_written, plain_value, quoted_or_range, value_of};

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
        assert_eq!(number_as_written("Field2"), Some(2));
        assert_eq!(number_as_written("field2"), None);
        assert_eq!(number_as_written("Field02"), None);
    }
}
