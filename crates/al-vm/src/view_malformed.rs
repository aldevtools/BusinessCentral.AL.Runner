//! A view given to `Record.SetView` or `RecordRef.SetView`, read by BC's rule where the view reader (`views::set_view_in`) refuses
//! or reads it otherwise. The rule, one walk over the text for any number of conditions:
//!
//! - A view is `WORD(...)` parts of the words VERSION, SORTING, ORDER and WHERE, each once, in any order and case. Another word raises.
//! - SORTING names fields, VERSION a number. A name of no field in a SORTING is dropped, an empty one raises.
//! - ORDER has one direction, or one for each field of the key the fields of SORTING start ([`Walk::directions`]).
//! - A condition of the WHERE is a name up to `=`, a keyword up to `(`, the value, then `,` or the `)` that ends the WHERE. The
//!   value of `CONST` or `0` is the text up to the first `)`, that of `FILTER` or `1` the text up to the closing parenthesis,
//!   apart from what single quotes hold.
//! - Anything else raises `Invalid expression of type: table view.`, also an empty name, and the record keeps its view.
//! - A condition on a name of no field is dropped. [`Session::field_a_view_names`] is the one place that knows what a name names.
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
use crate::views::{FIELD_AT, balanced, invalid_view, split_top, view_parts, wrong_directions};
use al_builtins::assumptions::{Assumption, assume, with_marks_apart};
use al_builtins::filter::{FieldFilter, FilterExpr};
use al_builtins::native::{AlError, Signal, unpinned_text_error, unsupported};
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, RtType};
use al_data::TableDef;
use al_ir::FieldClass;
use std::cell::RefCell;
use std::collections::BTreeSet;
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
        /// The ORDER, which `text` leaves out, has a wrong number of directions: BC raises after it has set the key.
        wrong_directions: bool,
        /// See [`Kept::descending`].
        descending: Option<u32>,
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
    /// No name or number of a field, where the captions are not known: a translation file the runner cannot read, or the start
    /// of a field's name or caption in a session language no cell has.
    Unread,
    /// Another name in a session language no cell has: what the reader finds, a caption or nothing.
    AsTheReader(Option<usize>),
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
        self.read_and_set(of, rec, t, view)?;
        rec.borrow_mut().view_assumptions.remove(&KEY_LEFT);
        Ok(())
    }

    fn read_and_set(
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
        if view.contains(FIELD_AT) {
            return unsupported(format!("SetView with `{FIELD_AT}` in `{view}`"));
        }
        match self.read_view(t, view, of, temporary) {
            Reading::Reader => self.set_view(rec, t, view),
            // No cell raises the error inside a TestPage operation or a report merger subscriber that a used TryFunction
            // called: the reader's answer stays.
            Reading::Raises { .. } if self.used_try_set_aside() => self.set_view(rec, t, view),
            Reading::Raises { pinned } => {
                let of_the_reader = (!pinned).then(|| self.readers_answer(rec, t, view)).flatten();
                let e = self.invalid_view_in_language(view);
                flag(pinned || (of_the_reader.is_some() && of_the_reader == raised(&e).map(Err)));
                Err(e)
            }
            Reading::Unknown(why) => unsupported(why),
            Reading::As {
                text,
                empty,
                wrong_directions: raises,
                descending,
                pinned,
            } => {
                let before = rec.borrow().clone();
                let of_the_reader = (!pinned || raises).then(|| self.readers_answer(rec, t, view)).flatten();
                if let Err(e) = self.set_view(rec, t, &text) {
                    // A view BC refuses leaves the record as it was.
                    *rec.borrow_mut() = before;
                    if let Some(raised) = raised(&e) {
                        flag(pinned || of_the_reader == Some(Err(raised)));
                    }
                    return Err(e);
                }
                let mut r = rec.borrow_mut();
                if raises {
                    // The record keeps its filters and its direction, with the key of the view. The reader leaves the key it had.
                    let (key, adhoc) = (r.key, r.adhoc.clone());
                    *r = before;
                    let one_direction = r.field_descending == 0;
                    let same_key = (r.key, &r.adhoc) == (key, &adhoc);
                    if !same_key {
                        r.field_descending = 0;
                    }
                    (r.key, r.adhoc) = (key, adhoc);
                    let e = wrong_directions();
                    let as_the_reader = of_the_reader.is_some() && of_the_reader == raised(&e).map(Err);
                    match of {
                        _ if as_the_reader && same_key => {}
                        // Only the key differs from what the reader leaves: a read of it marks the assumption. Not for a record that
                        // a page, a report or an XmlPort runs on: the platform reads that one with no record method.
                        ViewOf::Record if as_the_reader && one_direction && self.local_variable(r.table) => {
                            r.view_assumptions.insert(KEY_LEFT);
                        }
                        _ => flag(false),
                    }
                    return Err(e);
                }
                if let Some(bits) = descending {
                    (r.ascending, r.field_descending) = (true, bits);
                }
                let group = r.filter_group;
                r.filters.retain(|f| f.group != group || !empty.contains(&f.field));
                r.filters.extend(empty.into_iter().map(|field| FieldFilter {
                    equal_ends: None,
                    lang: al_builtins::filter::filter_language(),
                    field,
                    expr: FilterExpr::EmptyViewValue,
                    group,
                }));
                // Where the reader sets the same view (above: raises the same error) from the text as written, the answer does not rest on the assumption.
                flag(pinned || of_the_reader == Some(Ok(ViewSet(r.clone()))));
                Ok(())
            }
        }
    }

    /// What the reader sets on `rec` from `view` as written, or the error it raises; `None` where it refuses. `rec` stays as it is.
    fn readers_answer(&mut self, rec: &Rc<RefCell<RecordState>>, t: &TableDef, view: &str) -> Option<Answer> {
        let before = rec.borrow().clone();
        let (set, _) = with_marks_apart(|| self.set_view(rec, t, view));
        let after = rec.replace(before);
        match set {
            Ok(()) => Some(Ok(ViewSet(after))),
            Err(e) => raised(&e).map(Err),
        }
    }

    /// BC writes the sentence in the language of the running call. The pinned cells have the English one, the cells of
    /// assumption `set-view-malformed-spelling` those of [`TRANSLATED`]; in another language only reading the text is refused.
    fn invalid_view_in_language(&self, view: &str) -> Signal {
        let language = self.platform_text_language();
        if language == Some(LANGUAGE_OF_THE_CELLS) {
            return invalid_view(view);
        }
        assume(Assumption::SetViewMalformedSpelling);
        Signal::Error(Box::new(match language.and_then(translated) {
            Some(l) => AlError {
                message: format!("{}: table view.{}{view}", l.invalid_expression, crate::records::BR),
                code: "DB:Ok".into(),
                ..Default::default()
            },
            None => unpinned_text_error(
                "DB:Ok",
                "SetView with a malformed view in a session language no cell has",
            ),
        }))
    }
}

/// In `RecordState::view_assumptions`: a SetView that raised for its ORDER left the record with a key on this assumption, and with
/// everything else as it was. A record method that reads the key marks it ([`read_by`]).
pub(crate) const KEY_LEFT: Assumption = Assumption::SetViewMalformedSpelling;

/// Whether `assumed` says nothing of the filters.
pub(crate) fn only_a_key_left(assumed: &BTreeSet<Assumption>) -> bool {
    assumed.iter().all(|a| *a == KEY_LEFT)
}

/// The assumptions of `assumed` that record method `method` reads: [`KEY_LEFT`] only where the key decides what it does.
pub(crate) fn read_by(method: RecordOp, mut assumed: BTreeSet<Assumption>) -> BTreeSet<Assumption> {
    let whatever_the_key = matches!(
        method,
        RecordOp::Ascending
            | RecordOp::CalcFields
            | RecordOp::CalcSums
            | RecordOp::ClearMarks
            | RecordOp::CopyFilter
            | RecordOp::CopyFilters
            | RecordOp::Count
            | RecordOp::CountApprox
            | RecordOp::FilterGroup
            | RecordOp::GetFilter
            | RecordOp::GetFilters
            | RecordOp::GetPosition
            | RecordOp::GetRangeMax
            | RecordOp::GetRangeMin
            | RecordOp::HasFilter
            | RecordOp::IsEmpty
            | RecordOp::Mark
            | RecordOp::MarkedOnly
            | RecordOp::SetCurrentKey
            | RecordOp::SetFilter
            | RecordOp::SetPosition
            | RecordOp::SetRange
            | RecordOp::SetRecFilter
    );
    if whatever_the_key {
        assumed.remove(&KEY_LEFT);
    }
    assumed
}

/// The outcome of a view, to compare two readings: [`ViewSet`], or [`raised`].
type Answer = Result<ViewSet, (String, String)>;

/// The code and the text of an error AL code can catch.
fn raised(e: &Signal) -> Option<(String, String)> {
    match e {
        Signal::Error(e) => Some((e.code.to_string(), e.message.to_string())),
        _ => None,
    }
}

/// The parts of a record a view sets.
struct ViewSet(RecordState);

impl PartialEq for ViewSet {
    fn eq(&self, other: &ViewSet) -> bool {
        let order = |r: &RecordState| (r.key, r.adhoc.clone(), r.ascending, r.field_descending);
        let (a, b) = (&self.0.filters, &other.0.filters);
        order(&self.0) == order(&other.0) && a.len() == b.len() && a.iter().zip(b.iter()).all(|(f, g)| f.identical(g))
    }
}

/// A condition of a WHERE after its `=`.
struct Condition<'a> {
    /// The keyword as written.
    written: &'a str,
    /// The keyword is `FILTER` or `1`, not `CONST` or `0`.
    is_filter: bool,
    value: &'a str,
    /// `KEYWORD(value)`.
    cond: &'a str,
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
    temporary: bool,
    /// The receivers of the steps read so far.
    steps: Vec<Receivers>,
    /// The conditions read so far, as name and `KEYWORD(value)`.
    items: Vec<(&'a str, &'a str)>,
}

/// The walk ends before the end of the view: BC raises. With the receivers a pinned cell has for it.
struct Raises(Receivers);

/// What BC keeps of a view: the fields it sorts by, the conditions as text for the reader, and the fields it sets `FILTER()` on.
#[derive(Default)]
struct Kept {
    /// The fields to sort by; none is the primary key.
    sorting: Vec<usize>,
    /// The text of the ORDER.
    order: Option<String>,
    /// The ORDER has neither one direction nor one for each field of the key.
    wrong_directions: bool,
    /// The fields of the key that run descending, as bits, for an ORDER with one direction for each. BC leaves the primary key
    /// behind them ascending, as `SetAscending` does; the reader turns it around when every field is descending.
    descending: Option<u32>,
    conditions: Vec<String>,
    empty: Vec<usize>,
    /// A condition on a name of no field, which the reader drops where it is the only one.
    dropped: bool,
    /// The reader does not find the same in the text as written.
    rewritten: bool,
    /// The fields with a condition.
    fields: Vec<usize>,
    /// Why the reader's answer for a condition does not hold in a rewritten view.
    doubtful: Option<String>,
    unknown: Option<String>,
}

impl Kept {
    /// The view for the reader, which names each field by its position ([`FIELD_AT`]).
    fn text(&self) -> String {
        let sorting: Vec<String> = self.sorting.iter().map(|p| format!("{FIELD_AT}{p}")).collect();
        let parts = [
            (!sorting.is_empty()).then(|| format!("SORTING({})", sorting.join(","))),
            (self.order.as_ref())
                .filter(|_| !self.wrong_directions && self.descending.is_none())
                .map(|o| format!("ORDER({o})")),
            (!self.conditions.is_empty()).then(|| format!("WHERE({})", self.conditions.join(","))),
        ];
        parts.into_iter().flatten().collect::<Vec<_>>().join(" ")
    }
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
            temporary,
        };
        let mut read = walk.parts();
        if let Ok((text, kept)) = &mut read {
            kept.rewritten |= (kept.dropped && walk.items.len() > 1) || !walk.as_the_reader();
            if (kept.rewritten || kept.wrong_directions) && kept.unknown.is_none() {
                // One quote in each of two values: the reader pairs them.
                let split_alike = conditions_of_the_reader(text).is_some_and(|c| c.len() == kept.conditions.len());
                let quotes = || format!("SetView with quotes in several values: `{view}`");
                let doubt = kept.doubtful.take().or_else(|| (!split_alike).then(quotes));
                // Where nothing else needs another text, a doubt gives the view to the reader as written. The reader counts the
                // fields of SORTING, not of the key: with another number it raises and keeps the key, with that number it sets
                // the view. No cell has a longer key beside a doubt, so that view is not raised here.
                if kept.rewritten {
                    kept.unknown = doubt;
                } else {
                    kept.rewritten = doubt.is_none();
                }
            }
        }
        let pinned = walk.steps.iter().all(|r| r.include(of, temporary));
        match read {
            // The reader raises for a view whose parentheses do not pair (corpus:"LT SetView Malformed"/SetView_WhereUnclosed).
            Err(Raises(receivers)) => Reading::Raises {
                pinned: view_parts(view).is_none() || (pinned && receivers.include(of, temporary)),
            },
            Ok((_, Kept { unknown: Some(why), .. })) => Reading::Unknown(why),
            Ok((_, Kept { rewritten: false, .. })) => Reading::Reader,
            Ok((text, kept)) => Reading::As {
                text,
                empty: kept.empty,
                wrong_directions: kept.wrong_directions,
                descending: kept.descending,
                pinned,
            },
        }
    }

    /// What a name in a view names, in any case. A number (`Field<n>` or the number alone) is the field with that number and never
    /// one that is called so. Otherwise BC looks for the name of a field, a caption, the first field whose name starts with the
    /// text, and the first one whose caption does, in the order the table and then its extensions declare them. The column
    /// `timestamp` comes before them, and the name of the SystemId field is `$systemId` (`SystemId`, no name in BC, keeps the
    /// reader's answer: al-runner issue 11863).
    fn field_a_view_names(&self, t: &TableDef, written: &str) -> Named {
        let reader = self.view_field(t, written).ok();
        let name = unquoted(written).unwrap_or(written).to_lowercase();
        let fields = 0..t.fields.len();
        let found = if TIMESTAMP == name || name.is_empty() {
            return Named::Timestamp;
        } else if let Some(id) = number_in_a_view(&name) {
            if id == 0 {
                return Named::Timestamp;
            }
            fields.clone().find(|&p| t.fields[p].id == id)
        } else if let Some(p) = fields.clone().find(|&p| t.fields[p].name.to_lowercase() == name) {
            Some(p)
        } else if !self.captions_are_measured() {
            let starts = |text: &str| text.to_lowercase().starts_with(&name);
            let (start_of_a_field, _) = with_marks_apart(|| {
                starts(TIMESTAMP)
                    || fields
                        .clone()
                        .any(|p| starts(name_in_a_view(&t.fields[p])) || starts(&self.field_caption(t, p)))
            });
            return match reader {
                None if start_of_a_field => Named::Unread,
                reader => Named::AsTheReader(reader),
            };
        } else {
            let captions: Vec<Option<String>> = fields.clone().map(|p| self.caption_a_view_reads(t, p)).collect();
            let captioned = |is: &dyn Fn(&str) -> bool| {
                captions
                    .iter()
                    .position(|c| c.as_ref().is_some_and(|c| is(&c.to_lowercase())))
            };
            let starts = |text: &str| text.starts_with(&name);
            if let Some(p) = captioned(&|c| c == name) {
                Some(p)
            } else if starts(TIMESTAMP) {
                return Named::Timestamp;
            } else {
                let found = fields
                    .clone()
                    .find(|&p| starts(&name_in_a_view(&t.fields[p]).to_lowercase()))
                    .or_else(|| captioned(&starts));
                let unread = |p: usize| captions[p].is_none();
                if found.is_none() && fields.clone().any(unread) {
                    return Named::Unread;
                }
                found
            }
        };
        match found {
            Some(p) if reader == Some(p) => Named::Field(p),
            Some(p) => Named::Otherwise(p),
            None => Named::Nothing,
        }
    }

    /// The session language is one the cells have the captions of.
    fn captions_are_measured(&self) -> bool {
        let language = self.global_language();
        language == LANGUAGE_OF_THE_CELLS || translated(language).is_some()
    }

    /// The caption of field `pos` a view reads in a session language the cells have: the one of that language, not the source
    /// caption beside it; the source caption where the field has none in that language. `None`: a translation file the runner
    /// cannot read.
    fn caption_a_view_reads(&self, t: &TableDef, pos: usize) -> Option<String> {
        let language = self.global_language();
        if language == LANGUAGE_OF_THE_CELLS {
            return Some(self.field_caption(t, pos));
        }
        if let Some(n) = t.fields[pos].id.checked_sub(FIRST_SYSTEM_FIELD) {
            // The other system fields have no translated caption that a cell shows: their names stand.
            let caption = translated(language).and_then(|l| l.system_captions.get(n as usize));
            return Some(caption.map_or(t.fields[pos].name.as_str(), |c| c).to_string());
        }
        if let Some(ml) = self.field_property(t, pos, "CaptionML")
            && self.field_property(t, pos, "Caption").is_none()
        {
            // A translation file with a unit for a CaptionML field has no cell.
            let entry = (!self.has_name_translation(t, pos))
                .then(|| al_builtins::format::ml_entry_in_language(&ml, language).ok())??;
            return Some(entry.0.unwrap_or_else(|| t.fields[pos].name.clone()));
        }
        // A view read by a translated caption runs through this module's own assumption.
        let (translated, _) = with_marks_apart(|| self.field_caption_translation(t, pos, true));
        Some(translated.ok()?.unwrap_or_else(|| self.field_caption(t, pos)))
    }
}

/// The name BC gives a field: its own, and `$systemId` for the SystemId field.
fn name_in_a_view(field: &al_data::FieldDef) -> &str {
    match field.id {
        FIRST_SYSTEM_FIELD => "$systemId",
        _ => &field.name,
    }
}

/// The number of `Field2`, `field 02`, `Field+2` or `2`.
fn number_in_a_view(name: &str) -> Option<u32> {
    let digits = name.strip_prefix("field").unwrap_or(name).trim();
    let digits = digits.strip_prefix('+').unwrap_or(digits);
    digits
        .bytes()
        .all(|b| b.is_ascii_digit())
        .then(|| digits.parse().ok())?
}

/// The name in `"name"`; `None` for one that does not start and end with a quote.
fn unquoted(name: &str) -> Option<&str> {
    name.strip_prefix('"')?.strip_suffix('"')
}

/// The value of a CONST condition and the text after its `)`; `s` starts after the `(`. A value in double quotes ends at the
/// second one, any other at the first `)`.
fn const_value(s: &str) -> Option<(&str, &str)> {
    let Some(inside) = s.trim_start().strip_prefix('"') else {
        return s.split_once(')');
    };
    let rest = &inside[inside.find('"')? + 1..];
    let after = rest.trim_start().strip_prefix(')')?;
    Some((&s[..s.len() - after.len() - 1], after))
}

/// The names of a SORTING and the text after its `)`; `s` starts after the `(`. The `)` is the first one with the end of the
/// view or another part behind it: a name may hold one.
fn sorting_names(s: &str) -> Option<(&str, &str)> {
    let ends = |after: &str| {
        let after = after.trim_start();
        let word = after.split_once('(').map(|(word, _)| word.trim().to_ascii_uppercase());
        after.is_empty() || word.is_some_and(|w| matches!(w.as_str(), "VERSION" | "SORTING" | "ORDER" | "WHERE"))
    };
    s.match_indices(')')
        .map(|(i, _)| (&s[..i], &s[i + 1..]))
        .find(|(_, after)| ends(after))
}

/// Whether the filter text `value` reads as anything but the value itself.
fn reads_as_a_filter(value: &str) -> bool {
    value.contains(['<', '>', '=', '|', '&', '*', '?', '@', '(', ')'])
        || value.contains("..")
        || value.trim().starts_with(['\'', '"'])
}

/// The filter text for the value `text` itself; a value in double quotes is the text between them. `None`: a value whose text
/// GetView writes otherwise than the runner. A value with a wildcard is BC's `='X*'`: it finds the rows, and reading its text is
/// refused where GetView writes it.
fn quoted(text: &str) -> Option<String> {
    let text = unquoted(text).unwrap_or(text);
    let equals = if text.contains(['*', '?']) { "=" } else { "" };
    let written_otherwise = text.starts_with(['\'', '@']);
    (!written_otherwise).then(|| format!("{equals}'{}'", text.replace('\'', "''")))
}

/// The value of a FILTER condition and the text after its `)`; `s` starts after the `(`. Parentheses pair; what stands between
/// two single quotes does not count, and neither does a quote without a second one.
fn filter_value(s: &str) -> Option<(&str, &str)> {
    let mut depth = 1usize;
    let mut quoted = false;
    for (i, c) in s.char_indices() {
        match c {
            '\'' if quoted => quoted = false,
            '\'' => quoted = s[i + 1..].contains('\''),
            '(' if !quoted => depth += 1,
            ')' if !quoted => {
                depth -= 1;
                if depth == 0 {
                    return (s[..i].trim() != "'").then(|| (&s[..i], &s[i + 1..]));
                }
            }
            _ => {}
        }
    }
    None
}

impl<'a> Walk<'a> {
    /// The parts of the view as text for the reader, and what they keep.
    fn parts(&mut self) -> Result<(String, Kept), Raises> {
        let mut kept = Kept::default();
        let mut words: Vec<String> = Vec::new();
        let mut rest = self.view.trim_start();
        self.step(rest.len() == self.view.len(), Receivers::Every);
        while !rest.is_empty() {
            let open = rest.find('(').ok_or(Raises(FLAGGED))?;
            let word = &rest[..open];
            let upper = word.trim().to_ascii_uppercase();
            if words.contains(&upper) {
                return Err(Raises(FLAGGED));
            }
            // The pinned cells have the WHERE last.
            self.step(!words.iter().any(|w| w == "WHERE"), Receivers::Every);
            let after = match upper.as_str() {
                "WHERE" => {
                    self.step(matches!(word, "WHERE" | "where"), Receivers::Every);
                    self.conditions(&rest[open + 1..], &mut kept)?
                }
                "SORTING" => {
                    let (inner, after) = sorting_names(&rest[open + 1..]).ok_or(Raises(FLAGGED))?;
                    self.sorting(inner, &mut kept)?;
                    self.steps.push(self.head(word, inner));
                    after
                }
                "VERSION" | "ORDER" => {
                    let (inner, after) = balanced(&rest[open..]).ok_or(Raises(FLAGGED))?;
                    let unread = match upper.as_str() {
                        "VERSION" => inner.trim().parse::<i32>().is_err(),
                        _ => inner.trim().is_empty(),
                    };
                    if unread {
                        return Err(Raises(FLAGGED));
                    }
                    self.steps.push(self.head(word, inner));
                    if upper == "ORDER" {
                        kept.order = Some(inner.to_string());
                    }
                    after
                }
                _ => return Err(Raises(self.other_word(rest, open))),
            };
            words.push(upper);
            rest = after.trim_start();
            self.step(rest.is_empty() || rest.len() + 1 == after.len(), Receivers::Every);
        }
        self.directions(&mut kept);
        if !kept.wrong_directions && kept.sorting.iter().any(|&p| self.unsortable(p)) {
            // BC raises, the reader sorts.
            let why = "SetView with a SORTING of a FlowFilter, or of a FlowField on a temporary record";
            kept.unknown.get_or_insert(why.to_string());
        }
        Ok((kept.text(), kept))
    }

    /// An ORDER with several directions has one for each field of the key: the first one that starts with the fields of SORTING, the
    /// primary key without a field, and the fields of SORTING themselves where no key starts so. The reader counts the fields of
    /// SORTING, so it gets those of the key.
    fn directions(&self, kept: &mut Kept) {
        let directions: Vec<&str> = kept.order.iter().flat_map(|o| o.split(',')).map(str::trim).collect();
        if directions.len() < 2 {
            return;
        }
        let keys = &self.t.keys;
        let of_table = self.session.first_key_starting_with(self.t.object, keys, &kept.sorting);
        let key = of_table.map_or_else(|| kept.sorting.clone(), |k| keys[k].clone());
        let read: Option<Vec<bool>> = (directions.iter())
            .map(|d| match d.to_ascii_lowercase().as_str() {
                "ascending" | "0" => Some(false),
                "descending" | "1" => Some(true),
                _ => None,
            })
            .collect();
        // The reader refuses another word.
        let Some(descending) = read else { return };
        let count = descending.len();
        kept.wrong_directions = count != key.len();
        if count == key.len() && count < 32 {
            kept.descending = Some((0..count).filter(|&i| descending[i]).map(|i| 1 << i).sum());
        }
        // The reader counts the fields of SORTING, raises before it sets the key, and does not sort by fields without a key in
        // several directions.
        let mixed = descending.contains(&true) && descending.contains(&false);
        kept.rewritten |= key != kept.sorting && count == key.len();
        kept.rewritten |= of_table.is_none() && count == key.len() && mixed;
        if kept.wrong_directions && of_table.is_none() && !key.iter().all(|&p| self.orders_rows(p)) {
            let why = "SetView with a wrong number of directions for a SORTING of a Blob, a Media field, a FlowField or a FlowFilter";
            kept.doubtful.get_or_insert(why.to_string());
        }
        kept.sorting = key;
    }

    fn unsortable(&self, pos: usize) -> bool {
        match self.session.engine.field_facts[self.t.object as usize][pos].class {
            FieldClass::FlowFilter => true,
            _ => self.temporary && !self.t.fields[pos].stored,
        }
    }

    /// Whether field `pos` is one the table stores with a value that sorts, as every field in the cells about ORDER.
    fn orders_rows(&self, pos: usize) -> bool {
        use al_builtins::library_kind::LibraryKind::{Blob, Media, MediaSet};
        let field = &self.t.fields[pos];
        field.stored && !matches!(field.ty, RtType::Library(Blob | Media | MediaSet))
    }

    /// The fields of the SORTING of the names `inner`: the names of no field are dropped.
    fn sorting(&self, inner: &str, kept: &mut Kept) -> Result<(), Raises> {
        let names: Vec<&str> = inner.split(',').map(str::trim).collect();
        if names.iter().any(|n| n.is_empty()) {
            // corpus:"LT SetView Sorting NonKey"/SetView_SortingWithFieldNumbersAndErrors `empty_sorting`.
            return Err(Raises(if inner.trim().is_empty() {
                Receivers::Every
            } else {
                FLAGGED
            }));
        }
        let mut fields = Vec::new();
        for name in &names {
            match self.named(name, kept)? {
                Named::Field(pos) => fields.push(pos),
                Named::Otherwise(pos) => {
                    kept.rewritten = true;
                    fields.push(pos);
                }
                // The reader gives the primary key for one name of no field.
                Named::Nothing => {
                    kept.rewritten |=
                        names.len() > 1 || !self.reader_drops() || self.session.view_field(self.t, name).is_ok();
                }
                // `named` keeps the reason, or stops.
                Named::Timestamp | Named::Unread | Named::AsTheReader(_) => {}
            }
        }
        if (1..fields.len()).any(|i| fields[..i].contains(&fields[i])) {
            // BC's database refuses the statement, the reader sorts.
            kept.doubtful
                .get_or_insert("SetView with a SORTING of one field twice".to_string());
        }
        kept.sorting = fields;
        Ok(())
    }

    /// [`Session::field_a_view_names`], with the reason in `kept` for a name the runner cannot follow.
    fn named(&self, name: &str, kept: &mut Kept) -> Result<Named, Raises> {
        if name.starts_with('"') && (name.len() == 1 || !name.ends_with('"')) {
            return Err(Raises(FLAGGED));
        }
        let mut named = self.session.field_a_view_names(self.t, name);
        if let Named::AsTheReader(found) = named {
            kept.doubtful.get_or_insert(format!(
                "SetView with the name `{name}`, a caption or no field, in a session language no cell has"
            ));
            named = found.map_or(Named::Nothing, Named::Field);
        }
        if unquoted(name).unwrap_or(name).eq_ignore_ascii_case("SystemId") {
            // BC knows no such name, only `$systemId`; the reader's answer stays where the view is one it reads.
            kept.doubtful
                .get_or_insert(format!("SetView with the name `{name}` (al-runner issue 11863)"));
        }
        if let Named::Field(pos) | Named::Otherwise(pos) = named
            && self.t.fields[pos].name.eq_ignore_ascii_case("SystemRowVersion")
        {
            // BC gives this field another number and the caption `timestamp`.
            kept.doubtful.get_or_insert(format!("SetView with the name `{name}`"));
        }
        let why = match named {
            Named::Timestamp => format!("SetView with the name `{name}`, the column timestamp"),
            Named::Unread => {
                format!("SetView with the name `{name}` where a caption in the session language is not read")
            }
            Named::Nothing if user_name_field(name) => format!(
                "a view condition on the user-name system FlowField `{name}` (filters on it are not supported yet)"
            ),
            _ => return Ok(named),
        };
        kept.unknown.get_or_insert(why);
        Ok(Named::Timestamp)
    }

    /// The reader drops a name of no field as BC does. A translated session language has captions the reader does not know; in one
    /// no cell has, the reader's answer stays.
    fn reader_drops(&self) -> bool {
        self.english || !self.session.captions_are_measured()
    }

    /// A step pinned on `receivers` in the spelling of the cells, which this one has or has not.
    fn step(&mut self, as_the_cells: bool, receivers: Receivers) {
        self.steps.push(if as_the_cells { receivers } else { FLAGGED });
    }

    /// A part before the WHERE: `SORTING(<field>)` (corpus:"LT SetView Malformed"/SetView_EmptyWhereWithSorting), `VERSION(1)` and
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
            let is_filter = matches!(keyword.as_str(), "FILTER" | "1");
            let inside = &after[open + 1..];
            let value = if is_filter {
                filter_value(inside)
            } else {
                const_value(inside)
            };
            let (value, tail) = value.ok_or(Raises(FLAGGED))?;
            if name.trim().is_empty() {
                let cell = match written {
                    "FILTER" => value.is_empty() || plain_value(value),
                    "CONST" => plain_value(value),
                    _ => false,
                };
                return Err(Raises(if cell && name.is_empty() {
                    Receivers::Every
                } else {
                    FLAGGED
                }));
            }
            let cond = after[..after.len() - tail.len()].trim();
            self.items.push((name.trim(), cond));
            self.condition(
                name,
                Condition {
                    written,
                    is_filter,
                    value,
                    cond,
                },
                kept,
            )?;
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
    fn condition(&mut self, written_name: &str, c: Condition, kept: &mut Kept) -> Result<(), Raises> {
        let name = written_name.trim();
        let pos = match self.named(name, kept)? {
            Named::Timestamp | Named::Unread | Named::AsTheReader(_) => {
                self.steps.push(FLAGGED);
                return Ok(());
            }
            Named::Nothing => {
                self.steps.push(self.dropped(written_name, c.written, c.value));
                let read = self.reader_drops() && droppable_unknown(name, c.cond);
                kept.dropped = true;
                kept.rewritten |= !read || self.session.view_field(self.t, name).is_ok();
                return Ok(());
            }
            Named::Field(pos) => {
                self.steps.push(self.own_condition(written_name, c.written, c.value));
                pos
            }
            Named::Otherwise(pos) => {
                self.steps
                    .push(self.start_of_a_name(written_name, pos, c.written, c.value));
                kept.rewritten = true;
                pos
            }
        };
        let ty = &self.t.fields[pos].ty;
        if kept.fields.contains(&pos) {
            // corpus:"LT SVR Multi Record"/SetView_SameFieldTwice, corpus:"LT SVR Multi RecordRef"/SetView_SameFieldTwice.
            self.steps.push(Receivers::Database);
        }
        kept.fields.push(pos);
        kept.empty.retain(|p| *p != pos);
        if c.is_filter && c.value.trim().is_empty() && !empty_filter_is_read(ty) {
            // corpus:"LT SVR Value Forms Record"/SetView_ValidThenEmptyFilter.
            self.steps.pop();
            let cell = matches!(ty, RtType::Code(_)) && self.own_field(written_name).is_some();
            self.step(
                cell && c.written == "FILTER" && c.value.is_empty(),
                Receivers::DatabaseRecord,
            );
            kept.empty.push(pos);
            kept.rewritten = true;
            return Ok(());
        }
        let mut cond = c.cond.to_string();
        if c.is_filter && c.value.trim() == "=" && !matches!(ty, RtType::Text(_)) {
            // BC raises, the reader takes the blank value.
            kept.unknown.get_or_insert(format!("SetView with `{}`", c.cond));
        }
        if !c.is_filter && reads_as_a_filter(c.value) {
            let why = format!(
                "SetView with a filter sign in `{}`, which CONST reads as part of the value",
                c.cond
            );
            match ty {
                RtType::Text(_) | RtType::Code(_) if let Some(text) = quoted(c.value.trim()) => {
                    kept.rewritten = true;
                    cond = format!("FILTER({text})");
                }
                // A member of that name: the reader finds it.
                RtType::Option(_) | RtType::Enum(..) if self.is_a_member(ty, c.value.trim()) => {
                    kept.doubtful.get_or_insert(why);
                }
                // The reader's own answer: it reads most of these texts as BC does.
                RtType::Date | RtType::Time | RtType::DateTime => {
                    kept.doubtful.get_or_insert(why);
                }
                _ => {
                    kept.unknown.get_or_insert(why);
                }
            }
        } else if !c.is_filter && matches!(ty, RtType::DateTime) && !c.value.trim().is_empty() {
            // BC takes the moment, the reader the day.
            kept.doubtful
                .get_or_insert(format!("SetView with a DateTime value in `{}`", c.cond));
        }
        kept.conditions.push(format!("{FIELD_AT}{pos}={cond}"));
        Ok(())
    }

    /// `value` is the name of a member of the Option or Enum type `ty` whose only filter signs are wildcards.
    fn is_a_member(&self, ty: &RtType, value: &str) -> bool {
        let named = match ty {
            RtType::Option(members) => members.iter().any(|m| m == value),
            RtType::Enum(id, ..) => {
                (self.session.enum_members_fn()(*id)).is_ok_and(|members| members.iter().any(|(_, m)| m == value))
            }
            _ => false,
        };
        named && !reads_as_a_filter(&value.replace(['*', '?'], ""))
    }

    /// The view reader splits the view into the same conditions. It does not where a name holds a comma or a parenthesis.
    fn as_the_reader(&self) -> bool {
        conditions_of_the_reader(self.view).is_some_and(|items| items == self.items)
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
                // corpus:"LT SVR Multi Record"/SetView_NoKeywordLast, corpus:"LT SVR Multi RecordRef"/SetView_NoKeywordLast.
                None if cond == "1" => return Receivers::Database,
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
        // A field called `Field99` that has another number has no pinned cell.
        if !self.english || self.t.fields.iter().any(|f| f.name.eq_ignore_ascii_case(name.trim())) {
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
            p != pos
                && (begins(&self.t.fields[p].name)
                    || self.session.caption_a_view_reads(self.t, p).is_some_and(|c| begins(&c)))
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
        // A field called `Field2` has no pinned cell.
        (number_in_a_view(&name.to_lowercase()).is_none() && spelled_as_the_cells(name) && self.field_of_the_cells(pos))
            .then_some(pos)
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

/// The conditions the view reader finds in `view`, as name and `KEYWORD(value)`; `None` for a view it does not read.
fn conditions_of_the_reader(view: &str) -> Option<Vec<(&str, &str)>> {
    let parts = view_parts(view)?;
    let items = (parts.iter())
        .filter(|(word, _)| word == "WHERE")
        .flat_map(|(_, inner)| split_top(inner, ','))
        .map(|item| item.split_once('='))
        .map(|item| item.map(|(name, cond)| (name.trim(), cond.trim())));
    items.collect()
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

/// What BC writes and reads in a session language the cells of assumption `set-view-malformed-spelling` have beside English.
struct Translated {
    language: i32,
    /// The sentence of the invalid view error before `: table view.`.
    invalid_expression: &'static str,
    /// The captions of SystemId, SystemCreatedAt, SystemCreatedBy, SystemModifiedAt and SystemModifiedBy, by field number.
    system_captions: [&'static str; 5],
}

const DUTCH: Translated = Translated {
    language: 1043,
    invalid_expression: "Ongeldige expressie met type",
    system_captions: [
        "Systeem-id",
        "Gemaakt om",
        "Gemaakt door",
        "Gewijzigd op",
        "Gewijzigd door",
    ],
};

/// German, French, Danish, Spanish, Dutch and Belgian Dutch.
const TRANSLATED: [Translated; 6] = [
    Translated {
        language: 1031,
        invalid_expression: "Ungültiger Ausdruck folgenden Typs",
        system_captions: [
            "System-ID",
            "Erstellt am",
            "Erstellt von",
            "Geändert am",
            "Geändert von",
        ],
    },
    Translated {
        language: 1036,
        invalid_expression: "Expression non valide du type\u{a0}",
        system_captions: ["ID système", "Créé à", "Créé par", "Modifié à", "Modifié par"],
    },
    Translated {
        language: 1030,
        invalid_expression: "Ugyldigt udtryk af typen",
        system_captions: [
            "System-id",
            "Oprettet kl.",
            "Oprettet af",
            "Redigeret kl.",
            "Redigeret af",
        ],
    },
    Translated {
        language: 1034,
        invalid_expression: "Expresión de tipo no válida",
        system_captions: [
            "Id. de sistema",
            "Hora de creación",
            "Autor",
            "Hora de modificación",
            "Autor de la modificación",
        ],
    },
    DUTCH,
    Translated {
        language: 2067,
        ..DUTCH
    },
];

fn translated(language: i32) -> Option<&'static Translated> {
    TRANSLATED.iter().find(|l| l.language == language)
}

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
