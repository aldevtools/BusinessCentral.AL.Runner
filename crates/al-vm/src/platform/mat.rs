//! A computed table whose rows are listed in full once, then scanned like a stored one.
//!
//! Entry points: `Entry`, `Mat`.

use al_builtins::filter::{FieldFilter, key_cmp};
use al_builtins::value::Value;
use al_data::{Row, Scan, StoreError, TableDef, position, position_cmp};
use std::borrow::Cow;
use std::cmp::Ordering;

/// One row of a listed table. A row that could not be worked out (the declaration says something
/// the provider does not understand) is `poison`: it has its key and the reason, and a read that
/// might touch it is refused, while a read that cannot (the key filters exclude it) is answered.
pub(crate) struct Entry {
    pub row: Row,
    pub poison: Option<String>,
    /// How many leading primary key columns of a poisoned row are known; the rest are placeholders
    /// that no filter may rule the row out by.
    pub known: usize,
    /// Row positions (beyond the key) whose value in a poisoned row is real: a filter on them can rule the row out.
    pub known_cols: Vec<usize>,
    /// A column of a poisoned row whose value is not known, and values it cannot have ([`Entry::with_none_of`]).
    pub none_of: NoneOf,
    /// The row is seen only by a lookup by its value in this column (see [`Entry::by_name_only`]); with a reason, a
    /// lookup that finds it refuses.
    pub name_only: Option<(usize, Option<String>)>,
    /// With `name_only`: the row stands in for rows a scan does see ([`Entry::in_name_set`]).
    pub name_set: bool,
    /// The row rests on an unprobed assumption: a read that returns or counts it marks it.
    pub assumed: Option<al_builtins::assumptions::Assumption>,
    /// Only the values of `assumed_cols` rest on `assumed`: a read that returns or counts the row marks nothing
    /// ([`Entry::assuming_only_in`]).
    pub assumed_only_in_cols: bool,
    /// The row's existence does not rest on `assumed`: a count of it marks nothing ([`Entry::assuming_when_returned`]).
    pub assumed_not_counted: bool,
    /// The further assumptions the row rests on: a read that returns or counts it marks each.
    pub also_assumed: Vec<al_builtins::assumptions::Assumption>,
    /// The columns whose values rest on `assumed`: a scan that filters on one of them marks it too ([`Entry::assuming_in`]).
    pub assumed_cols: Vec<usize>,
    /// Further columns that rest on an assumption ([`Entry::and_in`]).
    pub also_in: Vec<(al_builtins::assumptions::Assumption, Vec<usize>)>,
    /// What columns would hold if a long name were not cut ([`Entry::with_uncut`]).
    pub uncut: Vec<(usize, Value)>,
    /// The row is not listed, and a read that would have reached it marks ([`Entry::left_out`]).
    pub left_out: Option<al_builtins::assumptions::Assumption>,
    /// The row can sort anywhere among the keys with its known prefix ([`Entry::anywhere_in_prefix`]).
    pub ranged: bool,
}

impl Entry {
    pub(crate) fn ok(row: Row) -> Entry {
        Entry {
            row,
            poison: None,
            known: usize::MAX,
            known_cols: Vec::new(),
            none_of: None,
            name_only: None,
            name_set: false,
            assumed: None,
            also_assumed: Vec::new(),
            assumed_only_in_cols: false,
            assumed_not_counted: false,
            assumed_cols: Vec::new(),
            also_in: Vec::new(),
            uncut: Vec::new(),
            left_out: None,
            ranged: false,
        }
    }
    pub(crate) fn poisoned(key_only: Row, why: String) -> Entry {
        Entry {
            row: key_only,
            poison: Some(why),
            known: usize::MAX,
            known_cols: Vec::new(),
            none_of: None,
            name_only: None,
            name_set: false,
            assumed: None,
            also_assumed: Vec::new(),
            assumed_only_in_cols: false,
            assumed_not_counted: false,
            assumed_cols: Vec::new(),
            also_in: Vec::new(),
            uncut: Vec::new(),
            left_out: None,
            ranged: false,
        }
    }
    /// A row the listing does not have, on the word of assumption `a`: no read returns or counts it, and a count, a `Get`
    /// or a scan that would have reached it marks `a`.
    pub(crate) fn left_out(mut self, a: al_builtins::assumptions::Assumption) -> Entry {
        self.left_out = Some(a);
        self
    }
    /// A poisoned row of which only the first `known` primary key columns are real: it stands for
    /// every row that starts with them.
    pub(crate) fn poisoned_prefix(key_only: Row, known: usize, why: String) -> Entry {
        Entry {
            row: key_only,
            poison: Some(why),
            known,
            known_cols: Vec::new(),
            none_of: None,
            name_only: None,
            name_set: false,
            assumed: None,
            also_assumed: Vec::new(),
            assumed_only_in_cols: false,
            assumed_not_counted: false,
            assumed_cols: Vec::new(),
            also_in: Vec::new(),
            uncut: Vec::new(),
            left_out: None,
            ranged: false,
        }
    }
    /// A poisoned row that covers a range of keys: its known prefix with any value in the other columns. A scan is
    /// answered by that range, not by the place of the placeholder key ([`Mat::refuse_passed_ranges`]).
    pub(crate) fn anywhere_in_prefix(mut self) -> Entry {
        self.ranged = true;
        self
    }
    /// The positions of the columns of a poisoned row that hold real values.
    pub(crate) fn with_known_cols(mut self, cols: Vec<usize>) -> Entry {
        self.known_cols = cols;
        self
    }
    /// A poisoned row whose value in column `col` is none of `values` (ascending): a filter that keeps exactly one of
    /// them leaves the row out. It reads no unknown value, it only drops a row that cannot match.
    pub(crate) fn with_none_of(mut self, col: usize, values: std::sync::Arc<[i32]>) -> Entry {
        self.none_of = Some((col, values));
        self
    }
    /// A row only a lookup by its value in column `col` finds: a scan whose filters are an equality on `col` that the
    /// row meets and an equality on the leading key column sees it; a scan without a filter on `col`, or with one the
    /// row does not meet, and `get` do not. Any other shape that could reach it refuses, and so does every lookup that
    /// finds it when `refuse` gives a reason. The Field table's rowversion row (fields.rs).
    pub(crate) fn by_name_only(mut self, col: usize, refuse: Option<String>) -> Entry {
        self.name_only = Some((col, refuse));
        self
    }
    /// A stand-in for rows whose names are known to be among a set of names, but whose other values are not: a scan whose
    /// filters on `col` leave the stand-in's name out, or whose filters on the key columns and `known` columns leave the
    /// stand-in out, does not see it; every other scan, one without a filter on `col` included, refuses with `why`
    /// (the "Page Action" rows of area(Promoted), page_action_promoted.rs).
    pub(crate) fn in_name_set(mut self, col: usize, known: Vec<usize>, why: String) -> Entry {
        self.name_only = Some((col, Some(why)));
        self.name_set = true;
        self.known_cols = known;
        self
    }
    /// A row whose values rest on assumption `a`: every read that returns or counts it marks `a`.
    pub(crate) fn assuming(mut self, a: al_builtins::assumptions::Assumption) -> Entry {
        match self.assumed {
            Some(_) => self.also_assumed.push(a),
            None => self.assumed = Some(a),
        }
        self
    }
    /// A row whose values in columns `cols` rest on assumption `a`: every read that returns or counts it marks `a`, and so
    /// does a scan that filters or orders on one of those columns and whose filters on the row's real columns keep the row
    /// (the assumed value may be what leaves it out; [`Mat::seen_filtered`]).
    pub(crate) fn assuming_in(mut self, a: al_builtins::assumptions::Assumption, cols: Vec<usize>) -> Entry {
        self.assumed = Some(a);
        self.assumed_cols = cols;
        self
    }
    /// Columns `cols` rest on `a`, next to any other mark of the row: only a scan that filters or orders on one of them
    /// marks `a` here. Whoever reads one of them from the returned row marks `a` itself.
    pub(crate) fn and_in(mut self, a: al_builtins::assumptions::Assumption, cols: Vec<usize>) -> Entry {
        self.also_in.push((a, cols));
        self
    }
    /// The other values of assumed columns, those of a long name that is not cut: a filter or an order on such a column
    /// marks `long-object-name` only when it answers differently with them (`object_names::tells_apart`).
    pub(crate) fn with_uncut(mut self, values: Vec<(usize, Value)>) -> Entry {
        self.uncut = values;
        self
    }
    /// [`Entry::assuming_in`] for a row that a read can return without its assumed columns being looked at: only a scan that
    /// filters or orders on one of `cols` marks `a` here. Whoever reads one of them from the returned row marks `a` itself.
    pub(crate) fn assuming_only_in(mut self, a: al_builtins::assumptions::Assumption, cols: Vec<usize>) -> Entry {
        self.assumed_only_in_cols = true;
        self.assuming_in(a, cols)
    }
    /// A row the listing has whatever `a` says, with values in `cols` that rest on `a`: a read that returns the row marks
    /// `a` (a caller can then read any of its values), and so does a filter or an order on `cols`. A count does not.
    pub(crate) fn assuming_when_returned(mut self, a: al_builtins::assumptions::Assumption, cols: Vec<usize>) -> Entry {
        self.assumed_not_counted = true;
        self.assuming_in(a, cols)
    }
}

/// A column and the integers, ascending, its unknown value is not one of.
type NoneOf = Option<(usize, std::sync::Arc<[i32]>)>;

/// Whether a filter on the column of `none_of` keeps exactly one value and the row cannot have it.
fn filtered_to_none_of(none_of: &NoneOf, filters: &[FieldFilter]) -> bool {
    let Some((col, values)) = none_of else {
        return false;
    };
    filters
        .iter()
        .filter(|f| f.field == *col && f.group != al_builtins::filter::OR_GROUP)
        .any(|f| matches!(single_value_of(&f.expr), Some(Value::Integer(n)) if values.binary_search(&n).is_ok()))
}

/// The columns that rest on an assumption, each once, and the number of different assumptions of those columns.
fn assumed_summary(assumed_rows: &[ColumnMark]) -> (Box<[usize]>, usize) {
    let mut cols: Vec<usize> = assumed_rows.iter().flat_map(|(_, _, c)| c.iter().copied()).collect();
    cols.sort_unstable();
    cols.dedup();
    let mut kinds = Vec::new();
    for (_, a, _) in assumed_rows {
        if !kinds.contains(a) {
            kinds.push(*a);
        }
    }
    (cols.into_boxed_slice(), kinds.len())
}

/// Columns of one row that rest on an assumption: the row, the assumption, the columns.
type ColumnMark = (u32, al_builtins::assumptions::Assumption, Box<[usize]>);

/// Whether a filter keeps exactly one value: `SetRange(F, A)`, `SetRange(F, A, A)` or `SetFilter(F, 'A')`.
pub(crate) fn single_value(e: &al_builtins::filter::FilterExpr) -> bool {
    use al_builtins::filter::FilterExpr;
    match e {
        FilterExpr::Eq(_) => true,
        FilterExpr::Range(Some(a), Some(b)) => {
            key_cmp(std::slice::from_ref(a), std::slice::from_ref(b)) == Ordering::Equal
        }
        _ => false,
    }
}

/// Whether the alternative `alts` of a name filter can match `name` in no way: every part is a name or a wildcard
/// pattern (with or without `@`) of ASCII characters, and none matches `name` even without regard to case. A row a
/// lookup by name finds is still kept only when it passes the filter (`passes` at the end of
/// [`Mat::found_by_name`]), so such an alternative leaves the row out whether or not its lookup sees the row, which
/// is pinned only for an alternative of names (corpus:"LT FTS Timestamp Row Types"/ObserveTable). A part
/// of other characters, or of another kind, is not decided here (al-runner issue 8462).
fn misses_the_name(alts: &[al_builtins::filter::FilterExpr], name: &Value) -> bool {
    use al_builtins::filter::FilterExpr;
    let Some(text) = al_builtins::native::text_of(name).filter(|t| t.as_str().is_ascii()) else {
        return false;
    };
    alts.iter().all(|a| match a {
        FilterExpr::Eq(v) => al_builtins::native::text_of(v)
            .is_some_and(|t| t.as_str().is_ascii() && !t.as_str().eq_ignore_ascii_case(text.as_str())),
        FilterExpr::Like(p, _) => p.is_ascii() && !FilterExpr::Like(p.clone(), true).matches_checked(name),
        _ => false,
    })
}

/// The value a filter of a single value ([`single_value`]) keeps; `None` for any other filter.
pub(crate) fn single_value_of(e: &al_builtins::filter::FilterExpr) -> Option<Value> {
    use al_builtins::filter::FilterExpr;
    match e {
        FilterExpr::Eq(v) => Some(v.clone()),
        FilterExpr::Range(Some(a), Some(_)) if single_value(e) => Some(a.clone()),
        _ => None,
    }
}

/// All rows of one table, sorted by primary key.
pub(crate) struct Mat {
    /// The assumption marks made while the listing was built ([`Mat::listed`]).
    built: al_builtins::assumptions::HitBits,
    rows: Vec<Row>,
    poison: Vec<Option<String>>,
    known: Vec<usize>,
    known_cols: Vec<Vec<usize>>,
    none_of: Vec<NoneOf>,
    name_only: Vec<Option<(usize, Option<String>)>>,
    /// The columns some row of `name_only` is found by, each once: a filter on one of them keeps the scan off the memo
    /// (`passing`), decided without looking at the rows.
    name_only_cols: Box<[usize]>,
    /// Per row: a stand-in of a name set ([`Entry::in_name_set`]); empty when no row is one.
    name_set: Vec<bool>,
    /// Per row: the assumption a read of it marks ([`Entry::assuming`]); empty when no row has one.
    assumed: Vec<Option<al_builtins::assumptions::Assumption>>,
    /// The further assumptions of the rows that rest on more than one, by row.
    also_assumed: Vec<(u32, al_builtins::assumptions::Assumption)>,
    /// The rows whose assumption rests on their columns alone ([`Entry::assuming_only_in`]), in key order.
    unmarked_rows: Vec<u32>,
    /// The rows a count marks nothing for ([`Entry::assuming_when_returned`]), in key order.
    uncounted_rows: Vec<u32>,
    /// The rows with columns that rest on their assumption ([`Entry::assuming_in`]), in key order, each with those columns.
    assumed_rows: Vec<ColumnMark>,
    /// The uncut values ([`Entry::with_uncut`]) by row and column, in key order.
    uncut: Vec<(u32, usize, Value)>,
    /// The rows left out on an assumption's word ([`Entry::left_out`]), each with it.
    left_out: Vec<(Row, al_builtins::assumptions::Assumption)>,
    /// The rows of [`Entry::anywhere_in_prefix`], ascending.
    ranged: Vec<usize>,
    /// The columns of `assumed_rows`, each once, and how many different assumptions those rows rest on: a scan that reads
    /// none of the columns, or has marked every assumption, looks at no more of them (`seen_filtered`).
    assumed_cols: Box<[usize]>,
    assumed_kinds: usize,
    /// No row is poisoned. Only then are the values of the key columns all real, so the rows are in the order of
    /// the key and the filters on its leading columns bound a scan (`band`).
    clean: bool,
    /// Per column: some row leaves it unknown (`Value::Unknown`). A filter on such a column, or an order by it, is
    /// refused for a row that leaves it unknown, since whether that row passes or where it sorts is not known.
    unknown_cols: Box<[bool]>,
    /// Why every read refuses: a row's key holds a value the key order cannot place (`TableDef::check_primary_key`, the
    /// check every stored key passes; al-runner issue 7644). The rows are sorted and searched in that order, where such a
    /// value counts as equal, so no answer of the listing can be trusted.
    key_refusal: Option<String>,
    /// The rows that passed a set of filters, for a set seen before (`passing`): a lookup that scans a big listing
    /// on a column the key does not cover (the fields that relate to a table) repeats with the same filters.
    memo: Box<std::sync::Mutex<Memo>>,
}

/// The filter sets a big listing has been scanned with: how often, and for the repeated ones the indexes of the
/// rows that pass, in order.
#[derive(Default)]
struct Memo {
    seen: std::collections::HashMap<String, Seen>,
    /// The assumptions a scan with a set of filters and an order marked ([`Mat::seen_filtered`]): the same for every scan
    /// with them, since the listing never changes.
    marked: std::collections::HashMap<String, Vec<al_builtins::assumptions::Assumption>>,
}

/// How often a filter set was scanned with, and, from the second time on, the indexes of the rows that pass.
type Seen = (u32, Option<std::sync::Arc<Vec<u32>>>);

/// Listings with fewer rows than this are walked each time.
const MEMO_MIN_ROWS: usize = 2048;

/// How many filter sets a listing remembers; a listing that is scanned with more kinds stops remembering new ones.
const MEMO_MAX_SETS: usize = 256;

/// A listing that several threads read. `Value` is not `Send` because some variants hold `Rc`
/// handles; the rows of a listing are made of plain values only (checked when it is made), whose
/// only shared parts are `Arc`s, and a `Mat` is never changed after it is built.
pub(crate) struct SharedMat(Mat);

impl SharedMat {
    /// The listing for sharing, or the listing back when a row holds a handle (a provider listed
    /// something that cannot be shared between threads).
    pub(crate) fn try_new(m: Mat) -> Result<SharedMat, Box<Mat>> {
        if m.rows.iter().all(|row| row.iter().all(Value::is_plain)) {
            Ok(SharedMat(m))
        } else {
            Err(Box::new(m))
        }
    }
}

impl std::ops::Deref for SharedMat {
    type Target = Mat;
    fn deref(&self) -> &Mat {
        &self.0
    }
}

// SAFETY: `SharedMat::try_new` checked that every value is plain (no `Rc`, no `RefCell`); the
// remaining reference-counted parts are `Arc`s. The contents are read-only from then on.
unsafe impl Send for SharedMat {}
unsafe impl Sync for SharedMat {}

/// Per column of the table: whether a row that is not poisoned leaves it unknown.
fn unknown_cols(
    t: &TableDef,
    rows: &[Row],
    poison: &[Option<String>],
    name_only: &[Option<(usize, Option<String>)>],
) -> Box<[bool]> {
    let mut out = vec![false; t.fields.len()];
    for ((r, p), n) in rows.iter().zip(poison).zip(name_only) {
        if p.is_none() && n.is_none() {
            for (c, v) in r.iter().enumerate() {
                if matches!(v, Value::Unknown(_)) {
                    out[c] = true;
                }
            }
        }
    }
    out.into_boxed_slice()
}

#[cfg(test)]
thread_local! {
    /// How many rows `passes` looked at: the tests of the key band count what a scan reads.
    static ROWS_LOOKED_AT: std::cell::Cell<usize> = const { std::cell::Cell::new(0) };
    /// How many rows the bookkeeping of the rows only a lookup by name finds looked at: once per row when the listing is
    /// built ([`Mat::new`]), never per scan ([`Mat::passing`]).
    static NAME_ONLY_ROWS_SCANNED: std::cell::Cell<usize> = const { std::cell::Cell::new(0) };
    /// How many rows with assumed columns a scan looked at ([`Mat::seen_filtered`]): per scan, not per row of the listing.
    static ASSUMED_ROWS_LOOKED_AT: std::cell::Cell<usize> = const { std::cell::Cell::new(0) };
}

fn passes(row: &Row, filters: &[FieldFilter]) -> bool {
    #[cfg(test)]
    ROWS_LOOKED_AT.with(|c| c.set(c.get() + 1));
    al_builtins::filter::row_passes_checked(row, filters)
}

/// Whether a row known only by its key can pass: the filters on key columns are decided, the
/// others could go either way.
fn may_pass(t: &TableDef, row: &Row, known: usize, known_cols: &[usize], filters: &[FieldFilter]) -> bool {
    filters
        .iter()
        .filter(|f| f.group != al_builtins::filter::OR_GROUP)
        .filter(|f| {
            known_cols.contains(&f.field) || t.keys[0].iter().position(|k| *k == f.field).is_some_and(|i| i < known)
        })
        .all(|f| f.expr.matches_checked(&row[f.field]))
}

/// Why a filter on the row cannot be decided: it reads a column the row leaves unknown, and the filters on the
/// columns the row knows do not leave it out (all of them must hold, outside the cross-column OR group).
fn unknown_filtered<'a>(row: &'a Row, filters: &[FieldFilter]) -> Option<&'a str> {
    let why = filters.iter().find_map(|f| row[f.field].unknown())?;
    let or_group = filters.iter().any(|f| f.group == al_builtins::filter::OR_GROUP);
    let left_out = !or_group
        && filters
            .iter()
            .any(|f| row[f.field].unknown().is_none() && !f.expr.matches_checked(&row[f.field]));
    (!left_out).then_some(why)
}

/// [`unknown_filtered`] when `check` (no row leaves a column of the filters unknown, so the answer is `None` and the
/// scan of the filters is skipped: it ran for every row of a big listing).
#[inline]
fn unknown_filtered_if<'a>(check: bool, row: &'a Row, filters: &[FieldFilter]) -> Option<&'a str> {
    if check { unknown_filtered(row, filters) } else { None }
}

fn refusal(t: &TableDef, why: &str) -> StoreError {
    StoreError::Refused(format!("{}: {why}", t.name))
}

impl Mat {
    /// A listing that is kept and read again, as `list` computes it. A mark made while it is computed is the
    /// listing's, not the first reader's: every reader takes it ([`Mat::replay_build_marks`]), so test order and threads do
    /// not decide who is flagged. A mark that rests on single rows or columns belongs on their [`Entry`] instead.
    pub(crate) fn listed(list: impl FnOnce() -> Mat) -> Mat {
        use al_builtins::assumptions::{add_hit_bits, take_hit_bits};
        let before = take_hit_bits();
        let mut m = list();
        m.built = take_hit_bits();
        add_hit_bits(before);
        m
    }

    /// Marks what the listing was built on: call it for every reader of a kept listing.
    pub(crate) fn replay_build_marks(&self) {
        al_builtins::assumptions::add_hit_bits(self.built);
    }

    pub(crate) fn new(t: &TableDef, mut entries: Vec<Entry>) -> Mat {
        let mut left_out = Vec::new();
        entries.retain(|e| {
            left_out.extend(e.left_out.map(|a| (e.row.clone(), a)));
            e.left_out.is_none()
        });
        // Each row's key is built once: building it per comparison was most of the time of a
        // 37,000-row listing. The sort is stable and the first of equal keys stays, as before.
        let mut keyed: Vec<(Vec<Value>, Entry)> = entries.drain(..).map(|e| (t.primary_key(&e.row), e)).collect();
        // Only the known prefix of a poisoned row's key is a key value; the rest are placeholders.
        let key_refusal = keyed
            .iter()
            .find_map(|(pk, e)| t.check_primary_key(&pk[..e.known.min(pk.len())]).err())
            .map(|e| e.to_string());
        // A listing that refuses every read is not sorted: its keys do not compare.
        if key_refusal.is_none() {
            keyed.sort_by(|a, b| key_cmp(&a.0, &b.0));
            keyed.dedup_by(|a, b| key_cmp(&a.0, &b.0) == Ordering::Equal);
        }
        let mut rows = Vec::new();
        let mut poison = Vec::new();
        let mut known = Vec::new();
        let mut known_cols = Vec::new();
        let mut none_of = Vec::new();
        let mut name_only = Vec::new();
        let mut name_only_cols = Vec::new();
        let mut name_set = Vec::new();
        let mut assumed = Vec::new();
        let mut assumed_rows = Vec::new();
        let mut unmarked_rows = Vec::new();
        let mut uncounted_rows = Vec::new();
        let mut also_assumed = Vec::new();
        let mut ranged = Vec::new();
        let mut uncut = Vec::new();
        for (i, (_, e)) in keyed.into_iter().enumerate() {
            uncut.extend(e.uncut.into_iter().map(|(c, v)| (i as u32, c, v)));
            if e.ranged {
                ranged.push(i);
            }
            if let (false, Some(a)) = (e.assumed_cols.is_empty(), e.assumed) {
                assumed_rows.push((i as u32, a, e.assumed_cols.clone().into_boxed_slice()));
            }
            for (a, cols) in &e.also_in {
                assumed_rows.push((i as u32, *a, cols.clone().into_boxed_slice()));
            }
            if e.assumed_only_in_cols {
                unmarked_rows.push(i as u32);
            }
            if e.assumed_not_counted {
                uncounted_rows.push(i as u32);
            }
            also_assumed.extend(e.also_assumed.iter().map(|&a| (i as u32, a)));
            assumed.push(e.assumed);
            rows.push(e.row);
            poison.push(e.poison);
            known.push(e.known);
            known_cols.push(e.known_cols);
            none_of.push(e.none_of);
            #[cfg(test)]
            NAME_ONLY_ROWS_SCANNED.with(|n| n.set(n.get() + 1));
            if let Some((col, _)) = &e.name_only
                && !name_only_cols.contains(col)
            {
                name_only_cols.push(*col);
            }
            name_only.push(e.name_only);
            name_set.push(e.name_set);
        }
        if !name_set.contains(&true) {
            name_set = Vec::new();
        }
        let clean = poison.iter().all(Option::is_none);
        let unknown_cols = unknown_cols(t, &rows, &poison, &name_only);
        let (assumed_cols, assumed_kinds) = assumed_summary(&assumed_rows);
        if assumed.iter().all(Option::is_none) {
            assumed = Vec::new();
        }
        Mat {
            built: al_builtins::assumptions::HitBits::EMPTY,
            rows,
            poison,
            known,
            known_cols,
            none_of,
            name_only,
            name_only_cols: name_only_cols.into_boxed_slice(),
            name_set,
            assumed,
            also_assumed,
            unmarked_rows,
            uncounted_rows,
            assumed_rows,
            uncut,
            left_out,
            ranged,
            assumed_cols,
            assumed_kinds,
            clean,
            unknown_cols,
            key_refusal,
            memo: Default::default(),
        }
    }

    /// Whether poisoned row `i` could be one that `filters` keep.
    fn poisoned_may_pass(&self, t: &TableDef, i: usize, filters: &[FieldFilter]) -> bool {
        !filtered_to_none_of(&self.none_of[i], filters)
            && may_pass(t, &self.rows[i], self.known[i], &self.known_cols[i], filters)
    }

    /// Whether row `i` covers a range of keys ([`Entry::anywhere_in_prefix`]).
    fn is_ranged(&self, i: usize) -> bool {
        self.ranged.binary_search(&i).is_ok()
    }

    /// Refuses a scan that passed a key a ranged row can have: one after the position it started from, and before the
    /// row it found (with no position or no row, there is no such end). The one rule for ranged rows in a scan of any
    /// direction, position and order; the walks skip their placeholders. A row that `filters` leave out hides nothing.
    fn refuse_passed_ranges(&self, t: &TableDef, scan: &Scan, found: Option<&Row>) -> Result<(), StoreError> {
        if self.ranged.is_empty() {
            return Ok(());
        }
        let end = found.map(|r| position(t, scan.key, r));
        for &i in &self.ranged {
            if !self.poisoned_may_pass(t, i, scan.filters) {
                continue;
            }
            // The leading columns of the scan's order that the row knows, compared with the same columns of `at`: a key
            // that starts like the range has keys of the range on both sides.
            let pk = &t.keys[0];
            let known = &pk[..self.known[i].min(pk.len())];
            let prefix: Vec<Value> = (t.keys[scan.key].iter().chain(pk))
                .take_while(|c| known.contains(c))
                .map(|&c| self.rows[i][c].clone())
                .collect();
            let side = |at: &[Value]| {
                let n = prefix.len().min(at.len());
                let side = key_cmp(&prefix[..n], &at[..n]);
                if scan.ascending { side } else { side.reverse() }
            };
            if scan.after.is_none_or(|a| side(a) != Ordering::Less)
                && end.as_ref().is_none_or(|e| side(e) != Ordering::Greater)
                && let Some(why) = &self.poison[i]
            {
                return Err(refusal(t, why));
            }
        }
        Ok(())
    }

    /// Refuses every read of a listing whose keys the key order cannot place ([`Mat::key_refusal`]).
    fn refuse_unordered(&self) -> Result<(), StoreError> {
        self.key_refusal
            .as_ref()
            .map_or(Ok(()), |why| Err(StoreError::Refused(why.clone())))
    }

    /// Whether a filter of the set reads a column some row leaves unknown: only then are the rows checked one by one.
    fn filters_unknown(&self, filters: &[FieldFilter]) -> bool {
        filters
            .iter()
            .any(|f| self.unknown_cols.get(f.field).copied().unwrap_or(false))
    }

    /// The column marks of row `i`, in the list sorted by row.
    fn marks_of(&self, i: usize) -> &[ColumnMark] {
        let from = self.assumed_rows.partition_point(|m| (m.0 as usize) < i);
        let len = self.assumed_rows[from..].partition_point(|m| m.0 as usize == i);
        &self.assumed_rows[from..from + len]
    }

    /// Marks the rows left out on an assumption's word that `reached` says this read would have got to. A row whose
    /// assumption the test already carries is not looked at again: a scan asks this on every step.
    fn reach_left_out(&self, reached: impl Fn(&Row) -> bool) {
        for (r, a) in &self.left_out {
            if !al_builtins::assumptions::marked(*a) && reached(r) {
                al_builtins::assumptions::assume(*a);
            }
        }
    }

    /// Row `i` is read: mark the assumption it rests on, if any.
    #[inline]
    fn seen(&self, i: usize) {
        if let Some(Some(a)) = self.assumed.get(i)
            && self.unmarked_rows.binary_search(&(i as u32)).is_err()
        {
            al_builtins::assumptions::assume(*a);
        }
        for &(_, a) in self.also_of(i) {
            al_builtins::assumptions::assume(a);
        }
    }

    /// Row `i` is counted: as [`Mat::seen`], without the assumption of a row a count does not rest on.
    #[inline]
    fn counted(&self, i: usize) {
        if self.uncounted_rows.binary_search(&(i as u32)).is_err() {
            return self.seen(i);
        }
        for &(_, a) in self.also_of(i) {
            al_builtins::assumptions::assume(a);
        }
    }

    /// The further assumptions of row `i` ([`Entry::also_assumed`]), in the list sorted by row.
    #[inline]
    fn also_of(&self, i: usize) -> &[(u32, al_builtins::assumptions::Assumption)] {
        let from = self.also_assumed.partition_point(|&(j, _)| (j as usize) < i);
        let len = self.also_assumed[from..].partition_point(|&(j, _)| j as usize == i);
        &self.also_assumed[from..from + len]
    }

    /// A scan of the rows in `band` with `filters`, in the order of the columns `order`: mark the assumption of a row whose
    /// assumed columns ([`Entry::assuming_in`]) a filter or the order reads, when every filter on a real column of the row
    /// keeps it, whether the scan returns the row or not (the assumed value may be what leaves it out or puts another row
    /// first). A real column is one outside the row's assumed ones that holds a value: of a poisoned row only the known key
    /// prefix and the known columns. A filter of the cross-column OR group leaves no row out on its own.
    fn seen_filtered(&self, t: &TableDef, band: std::ops::Range<usize>, filters: &[FieldFilter], order: &[usize]) {
        // The usual step reads no assumed column: decided from the listing, not by looking at its rows.
        if !filters.iter().any(|f| self.assumed_cols.contains(&f.field))
            && !order.iter().any(|c| self.assumed_cols.contains(c))
        {
            return;
        }
        // A page walk repeats the scan with the same filters and order at every step, and the listing never changes: the marks of
        // the first scan are the marks of the rest.
        let key = format!("{filters:?}{order:?}");
        let remembered = self
            .memo
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .marked
            .get(&key)
            .cloned();
        if let Some(marks) = remembered {
            marks.into_iter().for_each(al_builtins::assumptions::assume);
            return;
        }
        let mut marked: Vec<al_builtins::assumptions::Assumption> = Vec::new();
        if self.cut_names_tell(t, band.clone(), filters, order) {
            marked.push(al_builtins::assumptions::Assumption::LongObjectName);
        }
        self.scan_assumed_rows(t, band, filters, order, &mut marked);
        marked.iter().copied().for_each(al_builtins::assumptions::assume);
        let mut memo = self.memo.lock().unwrap_or_else(|e| e.into_inner());
        if memo.marked.len() < MEMO_MAX_SETS {
            memo.marked.insert(key, marked);
        }
    }

    /// The uncut values of row `i`, in the list sorted by row.
    fn uncut_of(&self, i: usize) -> &[(u32, usize, Value)] {
        let from = self.uncut.partition_point(|u| (u.0 as usize) < i);
        let len = self.uncut[from..].partition_point(|u| u.0 as usize == i);
        &self.uncut[from..from + len]
    }

    /// Whether a scan of the rows in `band` answers differently with the uncut values (`object_names::tells_apart`).
    fn cut_names_tell(
        &self,
        t: &TableDef,
        band: std::ops::Range<usize>,
        filters: &[FieldFilter],
        order: &[usize],
    ) -> bool {
        let reads = |c: usize| filters.iter().any(|f| f.field == c) || order.contains(&c);
        if !self.uncut.iter().any(|u| reads(u.1)) {
            return false;
        }
        // Only a sort looks at rows without an uncut value: their place among the others is what may change.
        let sorts = self.uncut.iter().any(|u| order.contains(&u.1));
        let rows = band.filter(|&i| self.name_only[i].is_none() && self.poison[i].is_none());
        let pairs = rows.filter_map(|i| {
            let uncut = self.uncut_of(i);
            if uncut.is_empty() {
                return sorts.then(|| (&self.rows[i], Cow::Borrowed(&self.rows[i])));
            }
            let mut row = self.rows[i].clone();
            uncut.iter().for_each(|(_, c, v)| row[*c] = v.clone());
            Some((&self.rows[i], Cow::Owned(row)))
        });
        super::object_names::tells_apart(t, pairs, filters, order)
    }

    /// The assumptions `seen_filtered` marks, looked up row by row (each once, in `marked`).
    fn scan_assumed_rows(
        &self,
        t: &TableDef,
        band: std::ops::Range<usize>,
        filters: &[FieldFilter],
        order: &[usize],
        marked: &mut Vec<al_builtins::assumptions::Assumption>,
    ) {
        let from = self.assumed_rows.partition_point(|m| (m.0 as usize) < band.start);
        for (i, a, cols) in self.assumed_rows[from..]
            .iter()
            .take_while(|m| (m.0 as usize) < band.end)
        {
            #[cfg(test)]
            ASSUMED_ROWS_LOOKED_AT.with(|n| n.set(n.get() + 1));
            let i = *i as usize;
            // A column with an uncut value is decided by `cut_names_tell`, not by being read.
            let uncut = self.uncut_of(i);
            let reads_assumed = filters
                .iter()
                .map(|f| f.field)
                .chain(order.iter().copied())
                .any(|c| cols.contains(&c) && !uncut.iter().any(|u| u.1 == c));
            if !reads_assumed {
                continue;
            }
            let r = &self.rows[i];
            let of_row = self.marks_of(i);
            let real = |c: usize| {
                !of_row.iter().any(|(_, _, cols)| cols.contains(&c))
                    && r[c].unknown().is_none()
                    && (self.poison[i].is_none()
                        || self.known_cols[i].contains(&c)
                        || t.keys[0]
                            .iter()
                            .position(|k| *k == c)
                            .is_some_and(|p| p < self.known[i]))
            };
            let kept = filters
                .iter()
                .filter(|f| f.group != al_builtins::filter::OR_GROUP && real(f.field))
                .all(|f| f.expr.matches_checked(&r[f.field]));
            if kept {
                if !marked.contains(a) {
                    marked.push(*a);
                }
                // Another row of an assumption already marked adds nothing.
                if marked.len() == self.assumed_kinds {
                    return;
                }
            }
        }
    }

    /// The same listing with every row changed by `f` (the key columns must stay as they are).
    pub(crate) fn mapped(&self, f: impl Fn(&Row) -> Row) -> Mat {
        Mat {
            built: self.built,
            rows: self.rows.iter().map(f).collect(),
            poison: self.poison.clone(),
            known: self.known.clone(),
            known_cols: self.known_cols.clone(),
            none_of: self.none_of.clone(),
            name_only: self.name_only.clone(),
            name_only_cols: self.name_only_cols.clone(),
            name_set: self.name_set.clone(),
            assumed: self.assumed.clone(),
            also_assumed: self.also_assumed.clone(),
            unmarked_rows: self.unmarked_rows.clone(),
            uncounted_rows: self.uncounted_rows.clone(),
            assumed_rows: self.assumed_rows.clone(),
            uncut: self.uncut.clone(),
            left_out: self.left_out.clone(),
            ranged: self.ranged.clone(),
            assumed_cols: self.assumed_cols.clone(),
            assumed_kinds: self.assumed_kinds,
            clean: self.clean,
            unknown_cols: self.unknown_cols.clone(),
            key_refusal: self.key_refusal.clone(),
            memo: Default::default(),
        }
    }

    /// The entry of the row with key `pk`, with every mark it was built with: a listing built from some rows of this one
    /// keeps them. `None` when no row has that key.
    pub(crate) fn entry_of(&self, t: &TableDef, pk: &[Value]) -> Option<Entry> {
        let i = self.rows.binary_search_by(|r| key_cmp(&t.primary_key(r), pk)).ok()?;
        let assumed = self.assumed.get(i).copied().flatten();
        let assumed_cols = self
            .marks_of(i)
            .iter()
            .find(|(_, a, _)| Some(*a) == assumed)
            .map(|(_, _, c)| c.to_vec())
            .unwrap_or_default();
        Some(Entry {
            row: self.rows[i].clone(),
            poison: self.poison[i].clone(),
            known: self.known[i],
            known_cols: self.known_cols[i].clone(),
            none_of: self.none_of[i].clone(),
            name_only: self.name_only[i].clone(),
            name_set: self.name_set.get(i).copied().unwrap_or(false),
            assumed,
            also_assumed: self.also_of(i).iter().map(|&(_, a)| a).collect(),
            assumed_only_in_cols: self.unmarked_rows.binary_search(&(i as u32)).is_ok(),
            assumed_not_counted: self.uncounted_rows.binary_search(&(i as u32)).is_ok(),
            assumed_cols,
            also_in: self
                .marks_of(i)
                .iter()
                .filter(|(_, a, _)| Some(*a) != assumed)
                .map(|(_, a, c)| (*a, c.to_vec()))
                .collect(),
            uncut: self.uncut_of(i).iter().map(|(_, c, v)| (*c, v.clone())).collect(),
            left_out: None,
            ranged: self.is_ranged(i),
        })
    }

    /// Row `i` in key order, poisoned or not (a test walks the keys of a listing).
    pub(crate) fn row_at(&self, i: usize) -> Option<&Row> {
        self.rows.get(i)
    }

    pub(crate) fn get(&self, t: &TableDef, pk: &[Value]) -> Result<Option<Row>, StoreError> {
        self.refuse_unordered()?;
        // A poisoned row known only by a key prefix stands for every key that starts with it: a Get of such a key cannot
        // answer that the row is missing (the rows of platform metadata, pages, reports and permissions that a key prefix
        // alone names, `Entry::poisoned_prefix`).
        if !self.clean {
            for (i, row) in self.rows.iter().enumerate() {
                if let Some(why) = &self.poison[i]
                    && self.known[i] < pk.len()
                    && key_cmp(&t.primary_key(row)[..self.known[i]], &pk[..self.known[i]]) == Ordering::Equal
                {
                    return Err(refusal(t, why));
                }
            }
        }
        Ok(match self.rows.binary_search_by(|r| key_cmp(&t.primary_key(r), pk)) {
            Ok(i) if self.name_only[i].is_some() => None,
            Ok(i) => match &self.poison[i] {
                Some(why) => return Err(refusal(t, why)),
                None => {
                    self.seen(i);
                    Some(self.rows[i].clone())
                }
            },
            Err(_) => {
                self.reach_left_out(|r| key_cmp(&t.primary_key(r), pk) == Ordering::Equal);
                None
            }
        })
    }

    /// The indexes of the rows that can pass `filters`: those between the bounds the filters on the leading
    /// primary key columns give (ADR-035, as in the store: a row of the band may still fail, a row outside it
    /// cannot pass). The whole listing when the filters give no bound, or when a row is poisoned (its key
    /// columns may be placeholders, which do not sort).
    fn band(&self, t: &TableDef, filters: &[FieldFilter]) -> std::ops::Range<usize> {
        let all = 0..self.rows.len();
        if !self.clean {
            return all;
        }
        let Some(seek) = al_data::memory::Seek::of(t, 0, filters, self.rows.first()) else {
            return all;
        };
        let lo = self.rows.partition_point(|r| seek.before(r) == Some(true));
        let hi = self.rows.partition_point(|r| seek.after(r) != Some(true));
        lo..hi.max(lo)
    }

    /// The indexes of all rows that pass `filters`, once a big listing has been scanned twice with this set of
    /// filters; `None` for the first scan, for a small listing and for one with a poisoned row. The result is the
    /// same as testing each row: the listing never changes.
    fn passing(&self, t: &TableDef, filters: &[FieldFilter]) -> Option<std::sync::Arc<Vec<u32>>> {
        if !self.clean || self.rows.len() < MEMO_MIN_ROWS || filters.is_empty() || self.filters_unknown(filters) {
            return None;
        }
        // A row only a lookup by name finds is decided per scan (`found_by_name`), never from a memo.
        if !self.name_set.is_empty() || filters.iter().any(|f| self.name_only_cols.contains(&f.field)) {
            return None;
        }
        let key = format!("{filters:?}");
        {
            let mut memo = self.memo.lock().unwrap_or_else(|e| e.into_inner());
            if memo.seen.len() >= MEMO_MAX_SETS && !memo.seen.contains_key(&key) {
                return None;
            }
            let entry = memo.seen.entry(key.clone()).or_insert((0, None));
            if let Some(idx) = &entry.1 {
                return Some(idx.clone());
            }
            entry.0 += 1;
            if entry.0 < 2 {
                return None;
            }
        }
        let idx: std::sync::Arc<Vec<u32>> = std::sync::Arc::new(
            // Only the band the filters give is tested: a row outside it cannot pass (`band`), and the memo is
            // keyed by the filters, so every scan with them has the same band.
            self.band(t, filters)
                .filter(|&i| self.name_only[i].is_none() && passes(&self.rows[i], filters))
                .map(|i| i as u32)
                .collect(),
        );
        let mut memo = self.memo.lock().unwrap_or_else(|e| e.into_inner());
        if let Some(entry) = memo.seen.get_mut(&key) {
            entry.1 = Some(idx.clone());
        }
        Some(idx)
    }

    /// The first row at or after index `from` (walking towards `ascending`) that passes the
    /// filters; a row that cannot be worked out and might pass refuses.
    fn walk(
        &self,
        t: &TableDef,
        range: std::ops::Range<usize>,
        ascending: bool,
        filters: &[FieldFilter],
    ) -> Result<Option<Row>, StoreError> {
        if let Some(idx) = self.passing(t, filters) {
            // The rows that pass are known: the first one inside the range, from the side the scan comes from.
            let pick = if ascending {
                let k = idx.partition_point(|&i| (i as usize) < range.start);
                idx.get(k).copied().filter(|&i| (i as usize) < range.end)
            } else {
                let k = idx.partition_point(|&i| (i as usize) < range.end);
                k.checked_sub(1)
                    .map(|k| idx[k])
                    .filter(|&i| (i as usize) >= range.start)
            };
            return Ok(pick.map(|i| {
                self.seen(i as usize);
                self.rows[i as usize].clone()
            }));
        }
        let check_unknown = self.filters_unknown(filters);
        let at = |i: usize| -> Result<Option<Row>, StoreError> {
            let r = &self.rows[i];
            if self.name_only[i].is_some() {
                return Ok(self.found_by_name(t, i, filters, 0)?.then(|| {
                    self.seen(i);
                    r.clone()
                }));
            }
            match &self.poison[i] {
                Some(why) if !self.is_ranged(i) && self.poisoned_may_pass(t, i, filters) => Err(refusal(t, why)),
                Some(_) => Ok(None),
                None => {
                    if let Some(why) = unknown_filtered_if(check_unknown, r, filters) {
                        return Err(StoreError::Refused(why.to_string()));
                    }
                    Ok(passes(r, filters).then(|| {
                        self.seen(i);
                        r.clone()
                    }))
                }
            }
        };
        if ascending {
            for i in range {
                if let Some(r) = at(i)? {
                    return Ok(Some(r));
                }
            }
        } else {
            for i in range.rev() {
                if let Some(r) = at(i)? {
                    return Ok(Some(r));
                }
            }
        }
        Ok(None)
    }

    pub(crate) fn next(&self, t: &TableDef, scan: &Scan) -> Result<Option<Row>, StoreError> {
        let found = self.next_listed(t, scan)?;
        self.refuse_passed_ranges(t, scan, found.as_ref())?;
        // A scan reaches a left-out row that it would have answered before the row it found, or with no row found.
        let before = if scan.ascending {
            Ordering::Less
        } else {
            Ordering::Greater
        };
        let got = found
            .as_ref()
            .filter(|_| !self.left_out.is_empty())
            .map(|row| position(t, scan.key, row));
        self.reach_left_out(|r| {
            passes(r, scan.filters)
                && scan
                    .after
                    .is_none_or(|a| position_cmp(t, scan.key, r, a) == before.reverse())
                && got
                    .as_ref()
                    .is_none_or(|got| position_cmp(t, scan.key, r, got) == before)
        });
        Ok(found)
    }

    fn next_listed(&self, t: &TableDef, scan: &Scan) -> Result<Option<Row>, StoreError> {
        self.refuse_unordered()?;
        super::refuse_unpinned(scan.filters)?;
        let later = |r: &Row| match scan.after {
            None => true,
            Some(a) => {
                let o = position_cmp(t, scan.key, r, a);
                if scan.ascending {
                    o == Ordering::Greater
                } else {
                    o == Ordering::Less
                }
            }
        };
        if scan.key == 0 {
            // Sorted by this very key: start where the position says and walk.
            let start = match scan.after {
                None => 0,
                Some(a) => self
                    .rows
                    .partition_point(|r| position_cmp(t, 0, r, a) != Ordering::Greater),
            };
            let band = self.band(t, scan.filters);
            self.seen_filtered(t, band.clone(), scan.filters, &t.keys[0]);
            if scan.ascending {
                return self.walk(
                    t,
                    start.max(band.start)..self.rows.len().min(band.end),
                    true,
                    scan.filters,
                );
            }
            let end = match scan.after {
                None => self.rows.len(),
                Some(a) => self
                    .rows
                    .partition_point(|r| position_cmp(t, 0, r, a) == Ordering::Less),
            };
            return self.walk(t, band.start..end.min(band.end), false, scan.filters);
        }
        // An order by a column some row leaves unknown: that row's place is not known.
        let key_unknown = t
            .keys
            .get(scan.key)
            .is_some_and(|k| k.iter().any(|&c| self.unknown_cols.get(c).copied().unwrap_or(false)));
        let check_unknown = self.filters_unknown(scan.filters);
        self.seen_filtered(
            t,
            self.band(t, scan.filters),
            scan.filters,
            t.keys.get(scan.key).map_or(&[][..], |k| &k[..]),
        );
        let mut best: Option<(Vec<Value>, usize)> = None;
        for (i, r) in self.rows.iter().enumerate() {
            if self.name_only[i].is_some() {
                // Checked first: its place in the order is checked there.
                if !self.found_by_name(t, i, scan.filters, scan.key)? || !later(r) {
                    continue;
                }
            }
            // A row that passes the filters but whose place is not known: whether it comes later is not known either.
            else if key_unknown
                && self.poison[i].is_none()
                && unknown_filtered_if(check_unknown, r, scan.filters).is_none()
                && passes(r, scan.filters)
            {
                if let Some(why) = t.keys[scan.key].iter().find_map(|&c| r[c].unknown()) {
                    return Err(StoreError::Refused(why.to_string()));
                }
            }
            if !later(r) {
                continue;
            }
            if let Some(why) = &self.poison[i] {
                if !self.is_ranged(i) && self.poisoned_may_pass(t, i, scan.filters) {
                    return Err(refusal(t, why));
                }
                continue;
            }
            if let Some(why) = unknown_filtered_if(check_unknown, r, scan.filters) {
                return Err(StoreError::Refused(why.to_string()));
            }
            if !passes(r, scan.filters) {
                continue;
            }
            let pos = position(t, scan.key, r);
            let better = best.as_ref().is_none_or(|(b, _)| {
                let o = key_cmp(&pos, b);
                if scan.ascending {
                    o == Ordering::Less
                } else {
                    o == Ordering::Greater
                }
            });
            if better {
                best = Some((pos, i));
            }
        }
        Ok(best.map(|(_, i)| {
            self.seen(i);
            self.rows[i].clone()
        }))
    }

    /// Whether the row at `i`, which only a lookup by name finds ([`Entry::by_name_only`]), passes `filters` in a
    /// scan ordered by key `key`.
    ///
    /// An equality on the name finds the row, with or without a filter on the table number, and next to filters on
    /// its other columns, which apply as on any row: ObsoleteState `No` and `<>Removed`, Type, Class, Enabled, a
    /// TableNo range of one table and an alternative of two tables (corpus:"LT AJ Misc"/SG_FieldTable_RowVersion_NameWithOtherFilters
    /// SG_FieldTable_RowVersion_NameWithOtherFilters, corpus:"LT AJ Misc"/SG_FieldTable_RowVersion_NameAlone _NameAlone; Data Type Management.FindFieldByName
    /// corpus:"LT AJ Misc"/SG_FieldTable_RowVersion_FindFieldByName). A case-insensitive (`@TIMESTAMP`), wildcard (`times*`) or alternative (`timestamp|No.`) filter on
    /// the name does not see it (corpus:"LT AJ Misc"/SG_FieldTable_RowVersion_NameWithOtherFilters), nor does a not-equal, an `&` of not-equals, a comparison or a range
    /// (corpus:"LT R6 Field Name Filter"/NotEqual_FourAuditNames, corpus:"LT R6 Field Name Filter"/NotEqual_OneName, corpus:"LT R6 Field Name Filter"/OtherOperators). An alternative with a wildcard that cannot match the row's name
    /// leaves it out ([`misses_the_name`]); another form of name filter, and a filter in the OR group, refuse.
    fn found_by_name(&self, t: &TableDef, i: usize, filters: &[FieldFilter], key: usize) -> Result<bool, StoreError> {
        super::refuse_unpinned(filters)?;
        use al_builtins::filter::FilterExpr;
        let r = &self.rows[i];
        let Some((col, refuse)) = &self.name_only[i] else {
            return Ok(false);
        };
        let col = *col;
        if self.name_set.get(i).copied().unwrap_or(false) {
            let known = |c: usize| c == col || t.keys[0].contains(&c) || self.known_cols[i].contains(&c);
            let left_out = filters.iter().any(|f| {
                f.group != al_builtins::filter::OR_GROUP && known(f.field) && !f.expr.matches_checked(&r[f.field])
            });
            return match (left_out, refuse) {
                (true, _) => Ok(false),
                (false, Some(why)) => Err(refusal(t, why)),
                (false, None) => Ok(false),
            };
        }
        let or_group = filters.iter().any(|f| f.group == al_builtins::filter::OR_GROUP);
        // No lookup by name: the row is not seen.
        if !filters.iter().any(|f| f.field == col) {
            return Ok(false);
        }
        if !or_group {
            for f in filters.iter().filter(|f| f.field == col) {
                let unseen = match &f.expr {
                    e if single_value(e) => !e.matches_checked(&r[col]),
                    FilterExpr::Like(..) => true,
                    // An alternative of names does not see it (corpus:"LT AJ Misc"/SG_FieldTable_RowVersion_NameWithOtherFilters; metadata/platform-tables/
                    // corpus:"LT FTS Timestamp Row Types"/ObserveTable with corpus:"LT FTS Timestamp Row Types"/FieldTable_TimestampRow_OwnTemporaryTypeTable on every probed kind of table). An alternative with a
                    // wildcard or a case-insensitive part refuses unless no part can match the row's name (next arm).
                    FilterExpr::Or(alts) if alts.iter().all(|a| matches!(a, FilterExpr::Eq(_))) => true,
                    // An alternative none of whose parts can match the row's name keeps it out whether or not the
                    // lookup sees it (al-runner issue 8462; [`misses_the_name`]).
                    FilterExpr::Or(alts) if misses_the_name(alts, &r[col]) => true,
                    FilterExpr::Or(_) => {
                        return Err(refusal(
                            t,
                            "a row only a lookup by name finds (the Field row of the rowversion, timestamp): an alternative filter on the name with a wildcard or a case-insensitive part is not pinned (only an alternative of names is: metadata/platform-tables/FieldTimestampRowTableTypes.al:103)",
                        ));
                    }
                    // A not-equal, an `&` of not-equals, a comparison and a range of two names do not see it either, with or
                    // without the Class, Enabled and ObsoleteState filters (corpus:"LT R6 Field Name Filter"/NotEqual_FourAuditNames, corpus:"LT R6 Field Name Filter"/NotEqual_OneName, corpus:"LT R6 Field Name Filter"/OtherOperators, staging
                    // r6980; al-runner issue 6995).
                    FilterExpr::Ne(_)
                    | FilterExpr::Lt(_)
                    | FilterExpr::Le(_)
                    | FilterExpr::Gt(_)
                    | FilterExpr::Ge(_)
                    | FilterExpr::Range(..) => true,
                    FilterExpr::And(parts) if parts.iter().all(|a| matches!(a, FilterExpr::Ne(_))) => true,
                    _ => {
                        return Err(refusal(
                            t,
                            "a row only a lookup by name finds (the Field row of the rowversion, timestamp): only an equality, a case-insensitive, a wildcard and an alternative filter on the name are pinned (types/AjMisc.al:689-731)",
                        ));
                    }
                };
                if unseen {
                    return Ok(false);
                }
            }
            // A table number the filters leave out: the row is not seen.
            let lead = t.keys[0].first().copied();
            if filters.iter().any(|f| {
                Some(f.field) == lead && r[f.field].unknown().is_none() && !f.expr.matches_checked(&r[f.field])
            }) {
                return Ok(false);
            }
        }
        if let Some(why) = refuse {
            return Err(refusal(t, why));
        }
        if or_group {
            return Err(refusal(
                t,
                "a row only a lookup by name finds (the Field row of the rowversion, timestamp): a filter in the OR group is not pinned (types/AjMisc.al:689-731)",
            ));
        }
        if let Some(why) = unknown_filtered(r, filters) {
            return Err(StoreError::Refused(why.to_string()));
        }
        if let Some(why) = t.keys.get(key).and_then(|k| k.iter().find_map(|&c| r[c].unknown())) {
            return Err(StoreError::Refused(why.to_string()));
        }
        Ok(passes(r, filters))
    }

    pub(crate) fn count(&self, t: &TableDef, filters: &[FieldFilter]) -> Result<usize, StoreError> {
        self.refuse_unordered()?;
        super::refuse_unpinned(filters)?;
        let mut n = 0;
        let band = self.band(t, filters);
        self.seen_filtered(t, band.clone(), filters, &[]);
        self.reach_left_out(|r| passes(r, filters));
        let check_unknown = self.filters_unknown(filters);
        for (i, r) in self.rows.iter().enumerate().skip(band.start).take(band.len()) {
            if self.name_only[i].is_some() {
                let found = self.found_by_name(t, i, filters, 0)?;
                if found {
                    self.counted(i);
                }
                n += usize::from(found);
                continue;
            }
            match &self.poison[i] {
                Some(why) if self.poisoned_may_pass(t, i, filters) => {
                    return Err(refusal(t, why));
                }
                Some(_) => {}
                None => {
                    if let Some(why) = unknown_filtered_if(check_unknown, r, filters) {
                        return Err(StoreError::Refused(why.to_string()));
                    }
                    let pass = passes(r, filters);
                    if pass {
                        self.counted(i);
                    }
                    n += usize::from(pass)
                }
            }
        }
        Ok(n)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_builtins::filter::FilterExpr;
    use al_builtins::value::RtType;
    use al_data::FieldDef;

    fn table() -> TableDef {
        let f = |id, name: &str, ty| FieldDef {
            id,
            name: name.into(),
            ty,
            stored: true,
            code_storage: Default::default(),
        };
        TableDef {
            object: 0,
            name: "T".into(),
            fields: vec![f(1, "ID", RtType::Integer), f(2, "Name", RtType::Text(None))],
            keys: vec![vec![0]],
            per_company: false,
        }
    }

    fn row(id: i32, name: &str) -> Row {
        vec![Value::Integer(id), Value::Text(name.into())]
    }

    fn mat() -> Mat {
        Mat::new(
            &table(),
            vec![
                Entry::ok(row(3, "c")),
                Entry::ok(row(1, "a")),
                Entry::poisoned(row(2, ""), "row 2 is not understood".into()),
            ],
        )
    }

    /// A listing with a row whose key holds a value the key order cannot place (a marked text, an unknown column) is sorted
    /// and searched in that order, where such a value counts as equal: every read of it refuses (al-runner issue 7644).
    #[test]
    fn a_listing_with_a_key_value_no_key_order_places_refuses_every_read() {
        let t = TableDef {
            keys: vec![vec![0, 1]],
            ..table()
        };
        let marked = format!("b{}", al_builtins::native::CALL_STACK_MARK);
        for bad in [Value::Text(marked.as_str().into()), Value::Unknown("not pinned".into())] {
            let mut r = row(2, "");
            r[1] = bad;
            let m = Mat::new(&t, vec![Entry::ok(row(1, "a")), Entry::ok(r)]);
            let pk = [Value::Integer(1), Value::Text("a".into())];
            assert!(m.get(&t, &pk).is_err());
            assert!(m.next(&t, &scan(&[], None, true)).is_err());
            assert!(m.count(&t, &[]).is_err());
        }
        // A placeholder past the known prefix of a poisoned row is not a key value: it is not checked.
        let mut r = row(2, "");
        r[1] = Value::Unknown("placeholder".into());
        let m = Mat::new(
            &t,
            vec![Entry::ok(row(1, "a")), Entry::poisoned_prefix(r, 1, "not known".into())],
        );
        assert_eq!(m.count(&t, &[id_filter(1, 1)]).unwrap(), 1);
    }

    /// A row built on an assumption marks it when a read returns or counts it, and only then.
    #[test]
    fn a_read_that_returns_or_counts_an_assumed_row_marks_its_assumption() {
        use al_builtins::assumptions::{Assumption, take_hits};
        let a = Assumption::FeatureKeyEnabledModify;
        let m = Mat::new(
            &table(),
            vec![Entry::ok(row(1, "a")), Entry::ok(row(2, "b")).assuming(a)],
        );
        let t = table();
        take_hits();
        assert!(m.get(&t, &[Value::Integer(1)]).unwrap().is_some());
        assert_eq!(m.count(&t, &[id_filter(1, 1)]).unwrap(), 1);
        assert!(m.next(&t, &scan(&[id_filter(1, 1)], None, true)).unwrap().is_some());
        assert!(!take_hits().contains(&a));
        assert!(m.get(&t, &[Value::Integer(2)]).unwrap().is_some());
        assert!(take_hits().contains(&a));
        assert_eq!(m.count(&t, &[]).unwrap(), 2);
        assert!(take_hits().contains(&a));
        let f = [id_filter(2, 2)];
        assert!(m.next(&t, &scan(&f, None, true)).unwrap().is_some());
        assert!(take_hits().contains(&a));
    }

    /// A row of which only a column is assumed marks nothing when a read returns or counts it, and marks its assumption when
    /// the scan filters or orders on that column.
    #[test]
    fn a_row_assumed_only_in_a_column_marks_on_a_filter_or_an_order_on_it() {
        use al_builtins::assumptions::{Assumption, take_hits};
        let a = Assumption::FeatureKeyEnabledModify;
        let mut t = table();
        t.keys.push(vec![1]);
        let m = Mat::new(
            &t,
            vec![
                Entry::ok(row(1, "a")),
                Entry::ok(row(2, "b")).assuming_only_in(a, vec![1]),
            ],
        );
        take_hits();
        assert!(m.get(&t, &[Value::Integer(2)]).unwrap().is_some());
        assert_eq!(m.count(&t, &[]).unwrap(), 2);
        let own = [id_filter(2, 2)];
        assert!(m.next(&t, &scan(&own, None, true)).unwrap().is_some());
        assert!(!take_hits().contains(&a));
        let by_name = Scan {
            key: 1,
            ..scan(&own, None, true)
        };
        assert!(m.next(&t, &by_name).unwrap().is_some());
        assert!(take_hits().contains(&a));
        let name = [FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 1,
            expr: FilterExpr::Eq(Value::Text("a".into())),
            group: 0,
        }];
        assert_eq!(m.count(&t, &name).unwrap(), 1);
        assert!(take_hits().contains(&a));
    }

    /// A page over the Field table steps through 100 000 rows, 20 000 of them assumed in one column (RelationFieldNo): a step
    /// whose filters and order read no assumed column, or whose filters keep the first assumed row, does not look at the
    /// other assumed rows (al-runner nightly: a codeunit of the Field table readers took 6.6 s, a step looked at every
    /// assumed row, so that a walk over the rows was quadratic).
    #[test]
    fn a_step_over_many_assumed_rows_does_not_look_at_each_of_them() {
        use al_builtins::assumptions::{Assumption, take_hits};
        let a = Assumption::FeatureKeyEnabledModify;
        let t = table();
        let m = Mat::new(
            &t,
            (1..=5000)
                .map(|i| {
                    let e = Entry::ok(row(i, &format!("n{}", i % 7)));
                    if i % 4 == 0 { e.assuming_in(a, vec![1]) } else { e }
                })
                .collect(),
        );
        let steps = |filters: &[FieldFilter]| {
            ASSUMED_ROWS_LOOKED_AT.with(|c| c.set(0));
            take_hits();
            let after = position(&t, 0, &row(2000, "x"));
            assert!(m.next(&t, &scan(filters, Some(&after), true)).unwrap().is_some());
            (ASSUMED_ROWS_LOOKED_AT.with(|c| c.get()), take_hits().contains(&a))
        };
        // No filter, the order by the key: no assumed column is read.
        assert_eq!(steps(&[]), (0, false));
        assert_eq!(steps(&[id_filter(1000, 4000)]), (0, false));
        // A filter on the assumed column that keeps the first assumed row marks it and looks at no other.
        let name_any = FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 1,
            expr: FilterExpr::Ne(Value::Text("none".into())),
            group: 0,
        };
        assert_eq!(steps(&[name_any]), (1, true));
    }

    /// Two assumptions among many assumed rows, the second one's row late in the listing: a scan marks both when a filter on the
    /// assumed column keeps both rows, marks only the first when a filter on a real column leaves the second one's row out, and a
    /// scan repeated with the same filters (a page walk) marks the same and looks at no assumed row again.
    #[test]
    fn a_repeated_scan_marks_what_the_first_one_marked_and_looks_at_no_assumed_row() {
        use al_builtins::assumptions::{Assumption, take_hits};
        let (a, b) = (
            Assumption::FeatureKeyEnabledModify,
            Assumption::ApiVersionListCommaJoined,
        );
        let t = table();
        let m = Mat::new(
            &t,
            (1..=5000)
                .map(|i| {
                    let e = Entry::ok(row(i, "n"));
                    match i {
                        4000 => e.assuming_in(b, vec![1]),
                        _ if i % 4 == 0 => e.assuming_in(a, vec![1]),
                        _ => e,
                    }
                })
                .collect(),
        );
        let name_any = FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 1,
            expr: FilterExpr::Ne(Value::Text("none".into())),
            group: 0,
        };
        let not_4000 = FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 0,
            expr: FilterExpr::Ne(Value::Integer(4000)),
            group: 0,
        };
        let step = |filters: &[FieldFilter]| {
            ASSUMED_ROWS_LOOKED_AT.with(|c| c.set(0));
            take_hits();
            let after = position(&t, 0, &row(2, "x"));
            assert!(m.next(&t, &scan(filters, Some(&after), true)).unwrap().is_some());
            let mut hits = take_hits();
            hits.sort();
            (ASSUMED_ROWS_LOOKED_AT.with(|c| c.get()), hits)
        };
        let mut both = vec![a, b];
        both.sort();
        // The second assumption's row is kept: both are marked, at the first step and at every later one.
        assert_eq!(step(std::slice::from_ref(&name_any)), (1000, both.clone()));
        assert_eq!(step(std::slice::from_ref(&name_any)), (0, both));
        // The second one's row is left out by a filter on a real column: only the first is marked, and every later step too.
        let left_out = [name_any, not_4000];
        assert_eq!(step(&left_out), (1250, vec![a]));
        assert_eq!(step(&left_out), (0, vec![a]));
        assert_eq!(step(&left_out), (0, vec![a]));
    }

    /// `position_cmp` is `key_cmp` of the position, for the primary key and a secondary one, with a place of any length.
    #[test]
    fn position_cmp_is_the_comparison_of_the_position() {
        let mut t = table();
        t.keys.push(vec![1]);
        for key in 0..2 {
            for (id, name) in [(1, "a"), (2, "b"), (3, "a")] {
                let r = row(id, name);
                for at in [
                    position(&t, key, &row(2, "a")),
                    position(&t, key, &row(3, "b")),
                    vec![Value::Integer(2)],
                    vec![],
                ] {
                    assert_eq!(position_cmp(&t, key, &r, &at), key_cmp(&position(&t, key, &r), &at));
                }
            }
        }
    }

    /// A row [`Entry::assuming_when_returned`]: a count of it marks nothing, a read that returns it marks, and so does a
    /// count that filters on an assumed column.
    #[test]
    fn a_row_assumed_when_returned_is_counted_without_a_mark() {
        use al_builtins::assumptions::{Assumption, take_hits};
        let a = Assumption::FeatureKeyEnabledModify;
        let t = table();
        let m = Mat::new(
            &t,
            vec![
                Entry::ok(row(1, "a")),
                Entry::ok(row(2, "b")).assuming_when_returned(a, vec![1]),
            ],
        );
        take_hits();
        assert_eq!(m.count(&t, &[]).unwrap(), 2);
        assert_eq!(m.count(&t, &[id_filter(2, 2)]).unwrap(), 1);
        assert!(!take_hits().contains(&a));
        assert!(m.get(&t, &[Value::Integer(2)]).unwrap().is_some());
        assert!(take_hits().contains(&a));
        let own = [id_filter(2, 2)];
        assert!(m.next(&t, &scan(&own, None, true)).unwrap().is_some());
        assert!(take_hits().contains(&a));
        let name = [FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 1,
            expr: FilterExpr::Eq(Value::Text("a".into())),
            group: 0,
        }];
        assert_eq!(m.count(&t, &name).unwrap(), 1);
        assert!(take_hits().contains(&a));
        let copy = Mat::new(&t, vec![m.entry_of(&t, &[Value::Integer(2)]).unwrap()]);
        assert_eq!(copy.count(&t, &[]).unwrap(), 1);
        assert!(!take_hits().contains(&a));
    }

    /// A listing built from some rows of another keeps their marks: the entry of a row comes back whole.
    #[test]
    fn the_entry_of_a_row_keeps_its_marks() {
        use al_builtins::assumptions::Assumption;
        let a = Assumption::FeatureKeyEnabledModify;
        let t = table();
        let m = Mat::new(
            &t,
            vec![
                Entry::ok(row(1, "a")).assuming(a),
                Entry::ok(row(2, "b")).assuming_in(a, vec![1]),
                Entry::ok(row(3, "c")),
                Entry::ok(row(5, "e")).assuming_only_in(a, vec![1]),
            ],
        );
        let e = m.entry_of(&t, &[Value::Integer(5)]).unwrap();
        assert_eq!(
            (e.assumed, e.assumed_only_in_cols, e.assumed_cols),
            (Some(a), true, vec![1])
        );
        let e = m.entry_of(&t, &[Value::Integer(1)]).unwrap();
        assert!(matches!(e.row[0], Value::Integer(1)));
        assert_eq!((e.assumed, e.assumed_cols), (Some(a), vec![]));
        let e = m.entry_of(&t, &[Value::Integer(2)]).unwrap();
        assert_eq!((e.assumed, e.assumed_cols), (Some(a), vec![1]));
        let e = m.entry_of(&t, &[Value::Integer(3)]).unwrap();
        assert_eq!((e.assumed, e.assumed_cols), (None, vec![]));
        assert!(m.entry_of(&t, &[Value::Integer(4)]).is_none());
    }

    /// A row whose Name rests on an assumption marks it when a scan filters or orders on Name and could see the row, also
    /// when the scan leaves it out; a scan whose key filters leave the row out marks nothing.
    #[test]
    fn a_mark_made_while_a_listing_is_built_goes_to_every_reader_of_it() {
        use al_builtins::assumptions::{Assumption, assume, take_hits};
        let (t, early, inside) = (
            table(),
            Assumption::FeatureKeyEnabledModify,
            Assumption::TextKeyAeSortsAsAe,
        );
        take_hits();
        assume(early);
        let m = Mat::listed(|| {
            assume(inside);
            Mat::new(&t, vec![Entry::ok(row(1, "a"))])
        });
        // The builder keeps the marks it had and gets none of the build's.
        assert_eq!(take_hits(), vec![early]);
        for _reader in 0..2 {
            m.replay_build_marks();
            assert_eq!(take_hits(), vec![inside]);
        }
    }

    #[test]
    fn a_filter_or_an_order_on_an_assumed_column_marks_the_rows_it_could_see() {
        use al_builtins::assumptions::{Assumption, take_hits};
        let a = Assumption::FeatureKeyEnabledModify;
        let mut t = table();
        t.keys.push(vec![1]);
        let m = Mat::new(
            &t,
            vec![Entry::ok(row(1, "a")), Entry::ok(row(2, "b")).assuming_in(a, vec![1])],
        );
        let name = |v: &str| FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 1,
            expr: FilterExpr::Eq(Value::Text(v.into())),
            group: 0,
        };
        take_hits();
        assert_eq!(m.count(&t, &[name("a")]).unwrap(), 1);
        assert!(take_hits().contains(&a));
        assert!(matches!(
            m.next(&t, &scan(&[name("a")], None, true)).unwrap().as_deref(),
            Some([Value::Integer(1), ..])
        ));
        assert!(take_hits().contains(&a));
        let by_name = Scan {
            key: 1,
            ..scan(&[], None, true)
        };
        assert!(matches!(
            m.next(&t, &by_name).unwrap().as_deref(),
            Some([Value::Integer(1), ..])
        ));
        assert!(take_hits().contains(&a));
        let own = [id_filter(1, 1), name("a")];
        assert_eq!(m.count(&t, &own).unwrap(), 1);
        assert!(m.next(&t, &scan(&own, None, true)).unwrap().is_some());
        assert!(
            m.next(
                &t,
                &Scan {
                    key: 1,
                    ..scan(&own, None, true)
                }
            )
            .unwrap()
            .is_some()
        );
        assert!(!take_hits().contains(&a));
    }

    /// A row with the uncut value of its column: a filter marks only when the two values answer it differently, a sort only
    /// when they place the rows differently.
    #[test]
    fn a_filter_or_an_order_marks_a_cut_name_only_when_the_uncut_one_answers_differently() {
        use al_builtins::assumptions::{Assumption, take_hits};
        let a = Assumption::LongObjectName;
        let mut t = table();
        t.keys.push(vec![1]);
        let cut = |id, name: &str, uncut: &str| {
            Entry::ok(row(id, name))
                .and_in(a, vec![1])
                .with_uncut(vec![(1, Value::Text(uncut.into()))])
        };
        let m = Mat::new(
            &t,
            vec![Entry::ok(row(1, "a")), cut(2, "bb", "bbz"), Entry::ok(row(3, "c"))],
        );
        let name = |v: &str| FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 1,
            expr: FilterExpr::Eq(Value::Text(v.into())),
            group: 0,
        };
        let by_name = |filters| Scan {
            key: 1,
            ..scan(filters, None, true)
        };
        take_hits();
        assert_eq!(m.count(&t, &[name("a")]).unwrap(), 1);
        assert!(m.next(&t, &scan(&[name("a")], None, true)).unwrap().is_some());
        assert!(m.next(&t, &by_name(&[])).unwrap().is_some());
        assert!(!take_hits().contains(&a));
        assert_eq!(m.count(&t, &[name("bb")]).unwrap(), 1);
        assert!(take_hits().contains(&a));
        assert_eq!(m.count(&t, &[name("bbz")]).unwrap(), 0);
        assert!(take_hits().contains(&a));
        // "bb" sorts before "bbc", "bbz" after it: the order is another one.
        let m = Mat::new(&t, vec![cut(2, "bb", "bbz"), Entry::ok(row(3, "bbc"))]);
        assert!(m.next(&t, &by_name(&[])).unwrap().is_some());
        assert!(take_hits().contains(&a));
        // Without the other row in the answer the order is the same.
        let third = [id_filter(2, 2)];
        let m = Mat::new(&t, vec![cut(2, "bb", "bbz"), Entry::ok(row(3, "bbc"))]);
        assert!(m.next(&t, &by_name(&third)).unwrap().is_some());
        assert!(!take_hits().contains(&a));
    }

    /// With a poisoned neighbor row (the band is then the whole table), a scan that filters or orders on an assumed column
    /// marks the assumed row only when every filter on a real column (the key, a known column of a poisoned row, a column
    /// outside the row's assumed ones) keeps the row.
    #[test]
    fn a_filter_on_a_real_column_that_leaves_the_assumed_row_out_marks_nothing() {
        use al_builtins::assumptions::{Assumption, take_hits};
        let a = Assumption::FeatureKeyEnabledModify;
        let mut t = table();
        t.fields.push(FieldDef {
            id: 3,
            name: "Kind".into(),
            ty: RtType::Text(None),
            ..t.fields[1].clone()
        });
        t.keys.push(vec![1]);
        let r = |id: i32, name: &str, kind: &str| {
            vec![Value::Integer(id), Value::Text(name.into()), Value::Text(kind.into())]
        };
        let m = Mat::new(
            &t,
            vec![
                Entry::ok(r(1, "a", "x")),
                Entry::ok(r(2, "b", "y")).assuming_in(a, vec![1]),
                Entry::poisoned(r(3, "", "z"), "row 3 is not understood".into()).with_known_cols(vec![2]),
            ],
        );
        let text = |field: usize, v: &str| FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field,
            expr: FilterExpr::Eq(Value::Text(v.into())),
            group: 0,
        };
        fn by_name(filters: &[FieldFilter]) -> Scan<'_> {
            Scan {
                key: 1,
                ..scan(filters, None, true)
            }
        }
        take_hits();
        // The key or a real column leaves the assumed row out.
        let kind_x = [text(2, "x"), text(1, "a")];
        assert_eq!(m.count(&t, &kind_x).unwrap(), 1);
        assert!(m.next(&t, &scan(&kind_x, None, true)).unwrap().is_some());
        let only_x = [text(2, "x")];
        assert!(m.next(&t, &by_name(&only_x)).unwrap().is_some());
        let own = [id_filter(1, 1), text(1, "a")];
        assert_eq!(m.count(&t, &own).unwrap(), 1);
        assert!(m.next(&t, &scan(&own, None, true)).unwrap().is_some());
        assert!(!take_hits().contains(&a));
        // A real column keeps it: the assumed value is what leaves it out, or what places it.
        let kind_y = [text(2, "y"), text(1, "a")];
        assert_eq!(m.count(&t, &kind_y).unwrap(), 0);
        assert!(take_hits().contains(&a));
        let only_y = [text(2, "y")];
        assert!(m.next(&t, &by_name(&only_y)).unwrap().is_some());
        assert!(take_hits().contains(&a));
    }

    fn scan<'a>(filters: &'a [FieldFilter], after: Option<&'a [Value]>, ascending: bool) -> Scan<'a> {
        Scan {
            key: 0,
            filters,
            ascending,
            after,
        }
    }

    fn id_filter(lo: i32, hi: i32) -> FieldFilter {
        FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 0,
            expr: FilterExpr::Range(Some(Value::Integer(lo)), Some(Value::Integer(hi))),
            group: 0,
        }
    }

    #[test]
    fn a_filter_or_an_order_on_a_column_a_row_leaves_unknown_refuses_and_the_rest_runs() {
        let mut t = table();
        t.keys.push(vec![1]);
        let unknown = Value::Unknown("the value of field 'Name' is not known".into());
        let m = Mat::new(
            &t,
            vec![Entry::ok(row(1, "a")), Entry::ok(vec![Value::Integer(2), unknown])],
        );
        // Without a filter on Name both rows count and come back, the unknown value with them.
        assert_eq!(m.count(&t, &[]).ok(), Some(2));
        let after_1 = [Value::Integer(1), Value::Integer(1)];
        assert!(matches!(m.next(&t, &scan(&[], Some(&after_1), true)), Ok(Some(r)) if r[1].unknown().is_some()));
        // A filter on ID that leaves row 2 out is decided.
        assert_eq!(m.count(&t, &[id_filter(1, 1)]).ok(), Some(1));
        // A filter on Name would read row 2's value: refused, with the reason.
        let name_is_a = FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 1,
            expr: FilterExpr::Eq(Value::Text("a".into())),
            group: 0,
        };
        let refused =
            |r: Result<_, StoreError>| matches!(r, Err(StoreError::Refused(w)) if w.contains("'Name' is not known"));
        assert!(refused(m.count(&t, std::slice::from_ref(&name_is_a)).map(|_| ())));
        // A scan from the end meets row 2 first; one from the start finds row 1 before it.
        assert!(refused(
            m.next(&t, &scan(std::slice::from_ref(&name_is_a), None, false))
                .map(|_| ())
        ));
        assert!(
            matches!(m.next(&t, &scan(std::slice::from_ref(&name_is_a), None, true)), Ok(Some(r)) if matches!(r[0], Value::Integer(1)))
        );
        // Unless the other filters leave the row out first.
        assert_eq!(m.count(&t, &[id_filter(1, 1), name_is_a]).ok(), Some(1));
        // An order by Name: the place of row 2 is not known.
        let by_name = Scan {
            key: 1,
            filters: &[],
            ascending: true,
            after: None,
        };
        assert!(refused(m.next(&t, &by_name).map(|_| ())));
    }

    #[test]
    fn a_row_a_decided_filter_leaves_out_is_not_refused_for_its_unknown_column() {
        let t = table();
        let unknown = Value::Unknown("the value of field 'Name' is not known".into());
        // The poisoned row makes the listing unclean: no band bounds the scan, every row is looked at.
        let m = Mat::new(
            &t,
            vec![
                Entry::ok(row(1, "a")),
                Entry::ok(vec![Value::Integer(2), unknown]),
                Entry::poisoned(row(3, ""), "not known".into()),
            ],
        );
        let name_is_a = FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 1,
            expr: FilterExpr::Eq(Value::Text("a".into())),
            group: 0,
        };
        assert_eq!(m.count(&t, &[id_filter(1, 1), name_is_a.clone()]).ok(), Some(1));
        assert!(
            matches!(m.next(&t, &scan(&[id_filter(1, 1), name_is_a.clone()], None, false)), Ok(Some(r)) if matches!(r[0], Value::Integer(1)))
        );
        // Row 2 passes the decided filter: still refused.
        assert!(matches!(
            m.count(&t, &[id_filter(1, 2), name_is_a]),
            Err(StoreError::Refused(_))
        ));
    }

    #[test]
    fn rows_come_back_in_key_order_and_a_poisoned_row_refuses_only_a_read_that_could_reach_it() {
        let (t, m) = (table(), mat());
        // The scan from the start reaches row 1, then would pass row 2.
        assert!(matches!(m.next(&t, &scan(&[], None, true)), Ok(Some(r)) if matches!(r[0], Value::Integer(1))));
        let after_1 = [Value::Integer(1), Value::Integer(1)];
        assert!(
            m.next(&t, &scan(&[], Some(&after_1), true)).is_err(),
            "row 2 might be the next row"
        );
        // A key filter that excludes row 2 is answered.
        let f = [id_filter(3, 9)];
        assert!(matches!(m.next(&t, &scan(&f, None, true)), Ok(Some(r)) if matches!(r[0], Value::Integer(3))));
        assert!(matches!(m.count(&t, &f), Ok(1)));
        // A keyed read of the poisoned row refuses; of a missing row answers none.
        assert!(m.get(&t, &[Value::Integer(2)]).is_err());
        assert!(matches!(m.get(&t, &[Value::Integer(9)]), Ok(None)));
        assert!(matches!(m.get(&t, &[Value::Integer(3)]), Ok(Some(_))));
        assert!(
            m.count(&t, &[]).is_err(),
            "a count over everything includes the poisoned row"
        );
    }

    #[test]
    fn a_descending_scan_starts_at_the_last_row() {
        let (t, m) = (table(), mat());
        let f = [id_filter(3, 9)];
        assert!(matches!(m.next(&t, &scan(&f, None, false)), Ok(Some(r)) if matches!(r[0], Value::Integer(3))));
    }

    #[test]
    fn a_row_known_by_a_key_prefix_stands_for_every_row_that_starts_with_it() {
        // Key (ID, Name): a row poisoned with only ID known must not be ruled out by a Name filter.
        let t = TableDef {
            keys: vec![vec![0, 1]],
            ..table()
        };
        let m = Mat::new(
            &t,
            vec![
                Entry::ok(row(1, "a")),
                Entry::poisoned_prefix(row(2, ""), 1, "rows of 2 are not known".into()),
            ],
        );
        let name_is_a = FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 1,
            expr: FilterExpr::Eq(Value::Text("a".into())),
            group: 0,
        };
        // The Name placeholder ("") does not match 'a', yet the row may hold an 'a': refused.
        assert!(m.count(&t, &[name_is_a]).is_err());
        // An ID filter that excludes 2 is decided by the known column.
        assert!(matches!(m.count(&t, &[id_filter(1, 1)]), Ok(1)));
        assert!(m.get(&t, &[Value::Integer(2), Value::Text("".into())]).is_err());
        // A Get of a key the row stands for, past its placeholder, is refused as well (al-runner issue 5790).
        assert!(m.get(&t, &[Value::Integer(2), Value::Text("b".into())]).is_err());
        assert!(
            m.get(&t, &[Value::Integer(1), Value::Text("a".into())])
                .unwrap()
                .is_some()
        );
        assert!(
            m.get(&t, &[Value::Integer(3), Value::Text("b".into())])
                .unwrap()
                .is_none()
        );
    }

    #[test]
    fn a_get_cannot_miss_a_row_whose_whole_key_is_unknown() {
        // One poisoned row with no key column known (`Entry::poisoned_prefix` with a prefix of 0).
        let t = table();
        let m = Mat::new(&t, vec![Entry::poisoned_prefix(row(0, ""), 0, "not measured".into())]);
        assert!(m.get(&t, &[Value::Integer(7)]).is_err());
    }

    #[test]
    fn a_poisoned_row_with_a_known_column_is_ruled_out_by_a_filter_on_that_column() {
        // Event Subscription: a subscriber to a page event is refused for its Published Function, but its publisher type is real.
        let t = table();
        let m = Mat::new(
            &t,
            vec![
                Entry::ok(row(1, "a")),
                Entry::poisoned(row(2, "page"), "not pinned".into()).with_known_cols(vec![1]),
            ],
        );
        let name = |n: &str| FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 1,
            expr: FilterExpr::Eq(Value::Text(n.into())),
            group: 0,
        };
        assert!(matches!(m.count(&t, &[name("a")]), Ok(1)));
        assert!(m.count(&t, &[name("page")]).is_err());
        assert!(m.count(&t, &[]).is_err());
    }

    // ---- the band of the primary key (the walk of a listing starts and ends where the key filters say) ----

    fn big() -> Mat {
        big_of(1000)
    }

    fn big_of(n: i32) -> Mat {
        Mat::new(
            &table(),
            (1..=n).map(|i| Entry::ok(row(i, &format!("n{}", i % 7)))).collect(),
        )
    }

    fn looked_at(f: impl FnOnce() -> R) -> (R, usize)
    where
        R: Sized,
    {
        ROWS_LOOKED_AT.with(|c| c.set(0));
        let r = f();
        (r, ROWS_LOOKED_AT.with(|c| c.get()))
    }

    type R = Result<Option<Row>, al_data::StoreError>;

    #[test]
    fn a_scan_with_a_filter_on_the_leading_key_field_reads_only_the_band() {
        let (t, m) = (table(), big());
        let f = [id_filter(500, 502)];
        let (r, n) = looked_at(|| m.next(&t, &scan(&f, None, true)));
        assert!(matches!(r, Ok(Some(r)) if matches!(r[0], Value::Integer(500))));
        assert!(n <= 3, "{n} rows looked at");
        // The step past the last row of the band reads nothing of the 498 rows after it.
        let last = position(&t, 0, &row(502, "n5"));
        let (r, n) = looked_at(|| m.next(&t, &scan(&f, Some(&last), true)));
        assert!(matches!(r, Ok(None)));
        assert!(n <= 1, "{n} rows looked at");
        // Descending starts at the top of the band.
        let (r, n) = looked_at(|| m.next(&t, &scan(&f, None, false)));
        assert!(matches!(r, Ok(Some(r)) if matches!(r[0], Value::Integer(502))));
        assert!(n <= 3, "{n} rows looked at");
        let (c, n) = looked_at(|| m.count(&t, &f).map(|c| Some(vec![Value::Integer(c as i32)])));
        assert!(matches!(c, Ok(Some(r)) if matches!(r[0], Value::Integer(3))));
        assert!(n <= 3, "{n} rows looked at");
    }

    #[test]
    fn a_big_listing_scanned_again_with_the_same_filters_does_not_look_at_every_row_again() {
        let (t, m) = (table(), big_of(5000));
        let name3 = [FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 1,
            expr: FilterExpr::Eq(Value::Text("n3".into())),
            group: 0,
        }];
        // The first scan walks; the second builds the list of passing rows; the third and later read it.
        let first = looked_at(|| m.next(&t, &scan(&name3, None, true)));
        assert!(matches!(first.0, Ok(Some(r)) if matches!(r[0], Value::Integer(3))));
        let _ = m.next(&t, &scan(&name3, None, true));
        let (r, n) = looked_at(|| m.next(&t, &scan(&name3, None, true)));
        assert!(matches!(r, Ok(Some(r)) if matches!(r[0], Value::Integer(3))));
        assert_eq!(n, 0, "answered from the list of passing rows");
        // The step past the last row that passes reads nothing either.
        let last = position(&t, 0, &row(4994, "n3"));
        let (r, n) = looked_at(|| m.next(&t, &scan(&name3, Some(&last), true)));
        assert!(matches!(r, Ok(None)) && n == 0, "{n}");
        let (r, n) = looked_at(|| m.next(&t, &scan(&name3, None, false)));
        assert!(
            matches!(r, Ok(Some(r)) if matches!(r[0], Value::Integer(4994))) && n == 0,
            "{n}"
        );
    }

    #[test]
    fn the_list_of_passing_rows_is_built_from_the_band_only() {
        let (t, m) = (table(), big_of(5000));
        let f = [
            id_filter(1000, 1099),
            FieldFilter {
                equal_ends: None,
                lang: al_builtins::filter::filter_language(),
                field: 1,
                expr: FilterExpr::Eq(Value::Text("n3".into())),
                group: 0,
            },
        ];
        let _ = m.next(&t, &scan(&f, None, true));
        // The second scan builds the list: it tests the 100 rows of the band, not the 5000 of the listing.
        let (r, n) = looked_at(|| m.next(&t, &scan(&f, None, true)));
        assert!(matches!(r, Ok(Some(r)) if matches!(r[0], Value::Integer(1004))));
        assert!(n <= 100, "{n} rows looked at");
        let (r, n) = looked_at(|| m.next(&t, &scan(&f, None, false)));
        assert!(matches!(r, Ok(Some(r)) if matches!(r[0], Value::Integer(1095))));
        assert_eq!(n, 0, "answered from the list");
    }

    /// Whether a filter reads the column of a row only a lookup by name finds is decided from the listing's columns, not
    /// by looking at every row on every step (issue 8599: a Field scan by TableNo looked at all its rows per Next).
    #[test]
    fn a_step_of_a_big_listing_does_not_look_at_every_row_for_its_name_only_columns() {
        let t = table();
        let name = |v: &str| FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field: 1,
            expr: FilterExpr::Eq(Value::Text(v.into())),
            group: 0,
        };
        let mut entries: Vec<Entry> = (1..=5000).map(|i| Entry::ok(row(i, &format!("n{}", i % 7)))).collect();
        entries.push(Entry::ok(row(6000, "timestamp")).by_name_only(1, None));
        let m = Mat::new(&t, entries);
        let by_id = [id_filter(1000, 1099)];
        NAME_ONLY_ROWS_SCANNED.with(|c| c.set(0));
        for _ in 0..3 {
            let _ = m.next(&t, &scan(&by_id, None, true));
        }
        assert_eq!(
            NAME_ONLY_ROWS_SCANNED.with(|c| c.get()),
            0,
            "rows looked at for the name-only check"
        );
        // A filter on another column is answered from the list of passing rows from the third scan on.
        assert!(m.passing(&t, &by_id).is_some());
        // A filter on the name-only column never is: the row is decided per scan (`found_by_name`).
        let by_name = [name("timestamp")];
        for _ in 0..3 {
            assert!(m.passing(&t, &by_name).is_none());
        }
        assert!(matches!(m.next(&t, &scan(&by_name, None, true)), Ok(Some(r)) if matches!(r[0], Value::Integer(6000))));
        // The listing a provider maps keeps its name-only columns.
        let mapped = m.mapped(|r| r.clone());
        for _ in 0..3 {
            assert!(mapped.passing(&t, &by_name).is_none());
        }
    }

    #[test]
    fn the_band_changes_no_answer() {
        use FilterExpr as E;
        let (t, m) = (table(), big());
        the_band_changes_no_answer_on(&t, &m);
        // A listing big enough to remember: every chain of Next runs three times, the last two from the list.
        let remembering = big_of(3000);
        for _ in 0..3 {
            the_band_changes_no_answer_on(&t, &remembering);
        }
        let _ = E::Eq(Value::Null);
    }

    fn the_band_changes_no_answer_on(t: &TableDef, m: &Mat) {
        use FilterExpr as E;
        let flt = |field, expr| FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field,
            expr,
            group: 0,
        };
        let int = |i| Value::Integer(i);
        let cases: Vec<Vec<FieldFilter>> = vec![
            vec![flt(0, E::Eq(int(7)))],
            vec![flt(0, E::Gt(int(990)))],
            vec![flt(0, E::Lt(int(4)))],
            vec![flt(0, E::Range(None, Some(int(2))))],
            vec![flt(0, E::Range(Some(int(1001)), None))],
            vec![
                flt(0, E::Range(Some(int(10)), Some(int(40)))),
                flt(1, E::Eq(Value::Text("n3".into()))),
            ],
            vec![flt(1, E::Eq(Value::Text("n3".into())))],
            vec![flt(0, E::Ne(int(1)))],
            vec![flt(0, E::Range(Some(int(30)), Some(int(20))))],
        ];
        for f in &cases {
            let want: Vec<i32> = m
                .rows
                .iter()
                .filter(|r| passes(r, f))
                .map(|r| match r[0] {
                    Value::Integer(i) => i,
                    _ => 0,
                })
                .collect();
            let mut got = Vec::new();
            let mut after: Option<Vec<Value>> = None;
            while let Ok(Some(r)) = m.next(t, &scan(f, after.as_deref(), true)) {
                if let Value::Integer(i) = r[0] {
                    got.push(i);
                }
                after = Some(position(t, 0, &r));
            }
            assert_eq!(got, want, "ascending, {f:?}");
            let mut back = Vec::new();
            let mut after: Option<Vec<Value>> = None;
            while let Ok(Some(r)) = m.next(t, &scan(f, after.as_deref(), false)) {
                if let Value::Integer(i) = r[0] {
                    back.push(i);
                }
                after = Some(position(t, 0, &r));
            }
            back.reverse();
            assert_eq!(back, want, "descending, {f:?}");
            assert!(matches!(m.count(t, f), Ok(n) if n == want.len()), "count, {f:?}");
        }
    }
}

/// [`Entry::anywhere_in_prefix`] against every row it can stand for.
#[cfg(test)]
mod ranged_tests {
    use super::*;
    use al_builtins::filter::FilterExpr;
    use al_builtins::value::RtType;
    use al_data::FieldDef;

    /// Rows (A, B) with the primary key A, B and the secondary keys B and A.
    fn table() -> TableDef {
        let f = |id, name: &str| FieldDef {
            id,
            name: name.into(),
            ty: RtType::Integer,
            stored: true,
            code_storage: Default::default(),
        };
        TableDef {
            object: 0,
            name: "T".into(),
            fields: vec![f(1, "A"), f(2, "B")],
            keys: vec![vec![0, 1], vec![1], vec![0]],
            per_company: false,
        }
    }

    fn row(a: i32, b: i32) -> Row {
        vec![Value::Integer(a), Value::Integer(b)]
    }

    const LISTED: [(i32, i32); 4] = [(1, 20), (1, 40), (3, 20), (3, 40)];

    fn listing(extra: Entry) -> Mat {
        let rows = LISTED.iter().map(|&(a, b)| Entry::ok(row(a, b)));
        Mat::new(&table(), rows.chain([extra]).collect())
    }

    fn equal(field: usize, value: i32) -> Vec<FieldFilter> {
        vec![FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field,
            expr: FilterExpr::Eq(Value::Integer(value)),
            group: 0,
        }]
    }

    fn same(a: &Option<Row>, b: &Option<Row>) -> bool {
        match (a, b) {
            (Some(a), Some(b)) => key_cmp(a, b) == Ordering::Equal,
            (a, b) => a.is_none() && b.is_none(),
        }
    }

    /// Every order, direction, position (or none) and filter, with the known prefix before, at and after each listed
    /// row, or no column known. An answer must be the one of every listing with a real row in the range. A refusal must
    /// have such a listing that answers otherwise, where the range is one stretch of the order and the filter reads
    /// a known column.
    #[test]
    fn a_read_is_answered_exactly_when_no_row_of_the_range_can_change_it() {
        let t = table();
        let filters = [
            vec![],
            equal(0, 1),
            equal(0, 2),
            equal(0, 3),
            equal(1, 20),
            equal(1, 30),
        ];
        let mut positions = vec![None];
        for a in 0..=4 {
            for b in [10, 20, 30, 40, 50] {
                positions.push(Some(row(a, b)));
            }
        }
        let (mut answered, mut refused) = (0, 0);
        for known_a in [None, Some(0), Some(1), Some(2), Some(3), Some(4)] {
            let placeholder = row(known_a.unwrap_or(0), 0);
            let known = usize::from(known_a.is_some());
            let ranged = listing(Entry::poisoned_prefix(placeholder, known, "not known".into()).anywhere_in_prefix());
            let mut real = Vec::new();
            for a in known_a.map_or(-1..=5, |a| a..=a) {
                for b in [5, 15, 20, 25, 30, 35, 40, 45, 55] {
                    if !LISTED.contains(&(a, b)) {
                        real.push(listing(Entry::ok(row(a, b))));
                    }
                }
            }
            for f in &filters {
                let on_known = f.iter().all(|f| f.field < known);
                match ranged.count(&t, f) {
                    Ok(n) => assert!(real.iter().all(|m| matches!(m.count(&t, f), Ok(r) if r == n))),
                    Err(_) => {
                        let listed = LISTED.iter().filter(|&&(a, b)| passes(&row(a, b), f)).count();
                        let more = |m: &Mat| matches!(m.count(&t, f), Ok(r) if r != listed);
                        assert!(!on_known || real.iter().any(more), "refused for nothing: count {f:?}");
                    }
                }
                for (key, ascending, at) in (0..t.keys.len())
                    .flat_map(|k| [true, false].map(|d| (k, d)))
                    .flat_map(|(k, d)| positions.iter().map(move |p| (k, d, p)))
                {
                    let after = at.as_ref().map(|r| position(&t, key, r));
                    let scan = Scan {
                        key,
                        filters: f,
                        ascending,
                        after: after.as_deref(),
                    };
                    let what = format!("A {known_a:?}, key {key}, ascending {ascending}, after {at:?}, {f:?}");
                    let truths = || real.iter().map(|m| m.next(&t, &scan).expect("no unknown row"));
                    match ranged.next(&t, &scan) {
                        Ok(got) => {
                            answered += 1;
                            assert!(truths().all(|r| same(&r, &got)), "a wrong answer: {what}");
                        }
                        Err(_) => {
                            refused += 1;
                            let first = truths().next().expect("a real listing");
                            let decided = truths().all(|r| same(&r, &first));
                            assert!(!decided || key == 1 || !on_known, "refused for nothing: {what}");
                        }
                    }
                }
            }
        }
        assert!(
            answered > 100 && refused > 100,
            "{answered} answered, {refused} refused"
        );
    }
}

#[cfg(test)]
mod shared_tests {
    use super::*;
    use al_builtins::value::RtType;
    use al_data::FieldDef;

    fn def(ty: RtType) -> TableDef {
        TableDef {
            object: 0,
            name: "T".into(),
            fields: vec![FieldDef {
                id: 1,
                name: "F".into(),
                ty,
                stored: true,
                code_storage: Default::default(),
            }],
            keys: vec![vec![0]],
            per_company: false,
        }
    }

    #[test]
    fn a_listing_of_plain_values_can_be_shared() {
        let t = def(RtType::Integer);
        let m = Mat::new(&t, vec![Entry::ok(vec![Value::Integer(1)])]);
        fn is_send_sync<T: Send + Sync>(_: &T) {}
        is_send_sync(&SharedMat::try_new(m).ok().expect("plain"));
    }

    #[test]
    fn a_listing_holding_a_handle_cannot_be_shared() {
        let t = def(RtType::Integer);
        let handle = Value::List(Default::default());
        assert!(SharedMat::try_new(Mat::new(&t, vec![Entry::ok(vec![handle])])).is_err());
    }
}
