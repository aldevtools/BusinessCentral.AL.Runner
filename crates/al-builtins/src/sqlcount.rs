//! The values of `SessionInformation.SqlStatementsExecuted()` and `SqlRowsRead()` (issue 5580).
//!
//! BC counts real SQL work; the corpus pins properties of the count (the file header of corpus:"LT BL Sql Counters": "only
//! properties are observed (sign of a difference, equal or not)"), and the size of the change only for the shapes
//! corpus:"LT BL Sql Counters"/RoReset, corpus:"LT BL Sql Counters"/RoMeasure, corpus:"LT BL Sql Counters"/RoRepeat, corpus:"LT BL Sql Counters"/RoSeries, corpus:"LT BL Sql Counters"/RO_Counters_StatementBudget_Repro, corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Inserts, corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Reads, corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Writes measured (issue 5761). The runtime's counters are a model: the VM adds one for each pinned increase between two reads
//! (`al-vm/src/sqlcount.rs`). So a value read from a counter is tainted ([`Value::SqlCount`]): it may be stored in a
//! BigInteger or a Variant, passed on, and subtracted from another read of the same counter, and it may reach a comparison
//! only where the pins decide the answer:
//!
//! - a read against 0 with `>=` / `<` (not negative: corpus:"LT BL Sql Counters"/Counters_NotNegative, corpus:"Test Misc Types"/SessionInformation_SqlStatementsExecuted_NonNegative, corpus:"Test Misc Types"/SessionInformation_SqlRowsRead_NonNegative);
//! - two reads of the same counter with only classified segments between them (the same epoch), or a difference of two such
//!   reads against 0 or against another difference whose sign makes the answer certain (the sign of a change:
//!   corpus:"LT BL Sql Counters"/Mark, corpus:"LT BL Sql Counters"/Sign, corpus:"LT BL Sql Counters"/Counters_NothingBetween, corpus:"LT BL Sql Counters"/Counters_TableOperations, corpus:"LT BL Sql Counters"/Counters_TemporaryOperations).
//!
//! Two reads of one chain have between them only segments whose size the corpus pins (al-vm `sqlcount.rs`): their
//! difference is that size, a plain BigInteger (corpus:"LT BL Sql Counters"/RoReset, corpus:"LT BL Sql Counters"/RoMeasure, corpus:"LT BL Sql Counters"/RoRepeat, corpus:"LT BL Sql Counters"/RoSeries, corpus:"LT BL Sql Counters"/RO_Counters_StatementBudget_Repro, corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Inserts, corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Reads, corpus:"LT BL Sql Counters"/RO_Counters_Sizes_Writes). Where only a lower bound of a segment is pinned
//! (the first Insert into a table whose Global Triggers setup enables OnDatabaseInsert, corpus:"LT SZ Sql Budget"/SZ_FirstInsert_TriggerSetupRunsAl, corpus:"LT SZ Sql Budget"/Buffered), the
//! difference across it is [`SqlForm::AtLeast`]: it answers a comparison with a number only where the bound decides it.
//!
//! An Integer or a Decimal holds a read as a BigInteger does, and a Dictionary or List holds it as a value (not a key), with
//! the type of its slot kept (al-runner issue 6924; corpus:"LT BL Sql Counters" P6924_Counters_StoredInInteger_NotNegative,
//! P6924_Counters_StoredInDecimal_NotNegativeAndWhole, P6924_Counters_DictionaryOfGuidInteger_AddGetAndLaterDifference).
//! `Format` gives a marked text ([`crate::native::SQL_COUNT_TEXT_MARK`]): it may be passed on and logged
//! (P6924_Counters_FormattedInTelemetryDimension_NoError), and every text function that reads it refuses (`Txt::has_marker`).
//! `StrSubstNo` with a counter value (or its formatted text) as a value fills it in through `Format`, so its text is marked
//! the same way (al-runner issue 7129; al-vm `sqlcount::guard`).
//!
//! Two reads of one counter of different epochs (work no test pins ran between them) subtract to [`SqlForm::Unknown`]: it may
//! be stored, formatted and logged like the rest, and no arithmetic or comparison takes it (al-runner issue 6924).
//!
//! A value carries the assumptions [`ON_VALUE`] of the record methods it spans ([`SqlAssumed`]): a read of the counter does
//! not mark them, a use that reads the number does (arithmetic, a comparison: [`read_exact`]). A difference of two reads of
//! one chain across such a method stays a counter value ([`SqlForm::Exact`]) until a use reads it; `Format` of it gives the
//! marked text like any counter value and reads nothing, so a test that only logs it rests on none of them.
//!
//! Every other use (another number, the digits of the text, a record field, a key, `*`, `/`) would show the model's number,
//! which nothing pins: it is refused.
//!
//! The taint of `Value::SqlCount` (SessionInformation SQL counters, issues 5580, 5761, 5861): which
//! arithmetic and comparisons the pins answer, a plain number for the difference of two reads of one
//! chain (pinned sizes only), a lower bound (`SqlForm::AtLeast`) across a change only its bound is
//! pinned for, the refusal for every other use. Entry points: `arith`, `compare`, `order`, `refusal`.

use crate::assumptions::{Assumption, assume};
use crate::native::Signal;
use crate::ops::Arith;
use crate::value::{SqlCount, SqlCounter, SqlForm, SqlType, Value};
use std::cmp::Ordering;

/// The assumptions a counter value carries instead of the read marking them (al-vm `sqlcount.rs` `buffer_rule`): a test
/// that throws the value away or only stores it does not rest on them.
pub const ON_VALUE: [Assumption; 1] = [Assumption::SqlSetupAskReadPermission];

/// Per assumption of [`ON_VALUE`], how many logged record methods costed by it a counter value spans: a read counts those of
/// its counter's segments since the session's first read, a difference those between its two reads, a sum those of its parts.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct SqlAssumed([u32; ON_VALUE.len()]);

impl SqlAssumed {
    /// Counts one method costed by `a` when a value carries `a` ([`ON_VALUE`]); false for any other assumption.
    pub fn note(&mut self, a: Assumption) -> bool {
        let Some(i) = ON_VALUE.iter().position(|&o| o == a) else {
            return false;
        };
        self.0[i] = self.0[i].saturating_add(1);
        true
    }

    /// The methods of both.
    pub fn plus(self, other: SqlAssumed) -> SqlAssumed {
        self.per_id(other, u32::saturating_add)
    }

    /// The methods between two reads of one counter.
    fn between(self, other: SqlAssumed) -> SqlAssumed {
        self.per_id(other, u32::abs_diff)
    }

    fn per_id(self, other: SqlAssumed, f: fn(u32, u32) -> u32) -> SqlAssumed {
        SqlAssumed(std::array::from_fn(|i| f(self.0[i], other.0[i])))
    }

    fn is_empty(self) -> bool {
        self.0.iter().all(|&n| n == 0)
    }

    /// A use read the number: marks each assumption it spans a method of.
    fn mark(self) {
        for (a, n) in ON_VALUE.iter().zip(self.0) {
            if n != 0 {
                assume(*a);
            }
        }
    }
}

/// `v` as the plain number when it is a [`SqlForm::Exact`] difference, whose assumptions the use that asks marks: the one
/// reader of that number (`arith`, `compare`, `order`).
pub fn read_exact(v: &Value) -> Option<Value> {
    match v {
        Value::SqlCount(c) if c.form == SqlForm::Exact => {
            c.assumed.mark();
            Some(number(c.n, c.ty))
        }
        _ => None,
    }
}

/// Both operands with each [`SqlForm::Exact`] one read as its plain number ([`read_exact`]); `None` when neither is one.
fn read_exact_pair(l: &Value, r: &Value) -> Option<(Value, Value)> {
    match (read_exact(l), read_exact(r)) {
        (None, None) => None,
        (a, b) => Some((a.unwrap_or_else(|| l.clone()), b.unwrap_or_else(|| r.clone()))),
    }
}

/// Whether either operand is still a counter value.
fn either_count(l: &Value, r: &Value) -> bool {
    matches!(l, Value::SqlCount(_)) || matches!(r, Value::SqlCount(_))
}

/// The assumptions a comparison or order of `l` and `r` reads: those between two reads, else those of each operand that is
/// not a read (a read against 0 reads only that a counter is never negative).
fn compared(l: &Value, r: &Value) -> SqlAssumed {
    let of = |v: &Value| match v {
        Value::SqlCount(c) if !matches!(c.form, SqlForm::Read { .. }) => c.assumed,
        _ => SqlAssumed::default(),
    };
    match (l, r) {
        (Value::SqlCount(a), Value::SqlCount(b))
            if matches!((a.form, b.form), (SqlForm::Read { .. }, SqlForm::Read { .. })) =>
        {
            a.assumed.between(b.assumed)
        }
        _ => of(l).plus(of(r)),
    }
}

/// The assumptions of a counter value `v` (none for a plain number).
fn assumed_of(v: &Value) -> SqlAssumed {
    match v {
        Value::SqlCount(c) => c.assumed,
        _ => SqlAssumed::default(),
    }
}

/// The refusal for a use the pins do not decide.
pub fn refusal(what: &str) -> Signal {
    Signal::unsupported(refusal_text(what))
}

/// The text of [`refusal`].
pub fn refusal_text(what: &str) -> String {
    format!(
        "{what} of a SQL counter value (SessionInformation.SqlStatementsExecuted or SqlRowsRead): the corpus pins only that a \
         counter is not negative and the sign of its change around pinned operations, never a count"
    )
}

/// Whether `v` is a text that holds a formatted counter value (`Format` of one, [`crate::native::SQL_COUNT_TEXT_MARK`]).
pub fn formatted(v: &Value) -> bool {
    match v {
        Value::Text(t) | Value::Code(t) => t.has_marker() && t.as_str().contains(crate::native::SQL_COUNT_TEXT_MARK),
        _ => false,
    }
}

/// An operand of a tainted operation.
enum Opnd {
    Read(i64, SqlCounter, u32, u32, u32),
    Delta(i64),
    AtLeast(i64),
    Zero,
    Num(i64),
    Other,
}

fn opnd(v: &Value) -> Opnd {
    match v {
        Value::SqlCount(c) => match c.form {
            SqlForm::Read {
                counter,
                epoch,
                chain,
                floor,
            } => Opnd::Read(c.n, counter, epoch, chain, floor),
            SqlForm::Delta => Opnd::Delta(c.n),
            SqlForm::AtLeast => Opnd::AtLeast(c.n),
            // Nothing is known of it: no arithmetic and no comparison takes it. An exact difference is read as its number
            // before (`read_exact_pair`).
            SqlForm::Unknown | SqlForm::Exact => Opnd::Other,
        },
        Value::Integer(0) | Value::BigInteger(0) => Opnd::Zero,
        Value::Decimal(d) if d.is_zero() => Opnd::Zero,
        Value::Integer(n) => Opnd::Num(i64::from(*n)),
        Value::BigInteger(n) => Opnd::Num(*n),
        _ => Opnd::Other,
    }
}

fn delta(n: i64, ty: SqlType, assumed: SqlAssumed) -> Value {
    Value::SqlCount(SqlCount {
        n,
        form: SqlForm::Delta,
        ty,
        assumed,
    })
}

/// The number type of an operand: a counter value's slot, or the plain number's own type.
fn ty_of(v: &Value) -> SqlType {
    match v {
        Value::SqlCount(c) => c.ty,
        Value::Integer(_) => SqlType::Integer,
        Value::Decimal(_) => SqlType::Decimal,
        _ => SqlType::BigInteger,
    }
}

/// A plain number of type `ty` (a difference whose size the corpus pins).
fn number(n: i64, ty: SqlType) -> Value {
    match ty {
        SqlType::Integer => i32::try_from(n).map_or(Value::BigInteger(n), Value::Integer),
        SqlType::BigInteger => Value::BigInteger(n),
        SqlType::Decimal => Value::Decimal(n.into()),
    }
}

/// `v` with the type of its slot set to `ty`.
fn retyped(v: &Value, ty: SqlType) -> Value {
    match v {
        Value::SqlCount(c) => Value::SqlCount(SqlCount { ty, ..*c }),
        other => other.clone(),
    }
}

/// A counter value converted to a number type: it stays tainted, with the type of the slot (an Integer or Decimal slot,
/// corpus:"LT BL Sql Counters" P6924_Counters_StoredInInteger_NotNegative and P6924_Counters_StoredInDecimal_NotNegativeAndWhole);
/// `None` for any other type.
pub fn into_number(c: SqlCount, ty: SqlType) -> Value {
    Value::SqlCount(SqlCount { ty, ..c })
}

/// A counter value `v` (holding `c`) converted for a slot of type `t`: it stays tainted in a Variant and in a number slot, with
/// the slot's type (corpus:"LT BL Sql Counters" P6924_Counters_StoredInInteger_NotNegative, P6924_Counters_StoredInDecimal_NotNegativeAndWhole);
/// any other type would show its number, so it is refused.
pub fn convert(c: SqlCount, v: Value, t: &crate::value::RtType) -> Result<Value, Signal> {
    use crate::value::RtType as T;
    match t {
        T::Variant => Ok(v),
        T::BigInteger => Ok(into_number(c, SqlType::BigInteger)),
        T::Integer => Ok(into_number(c, SqlType::Integer)),
        T::Decimal => Ok(into_number(c, SqlType::Decimal)),
        _ => Err(refusal("a conversion to another type")),
    }
}

/// `Round(x, 1)` of a counter value: a count is whole, so it rounds to itself, a Decimal (corpus:"LT BL Sql Counters"
/// P6924_Counters_StoredInDecimal_NotNegativeAndWhole `Stmt = Round(Stmt, 1)`). `None` for any other precision.
pub fn round_whole(v: &Value, precision: Option<&Value>) -> Option<Value> {
    let one = match precision? {
        Value::Integer(n) => *n == 1,
        Value::BigInteger(n) => *n == 1,
        Value::Decimal(d) => *d == rust_decimal::Decimal::ONE,
        _ => false,
    };
    match v {
        Value::SqlCount(_) if one => Some(retyped(v, SqlType::Decimal)),
        _ => None,
    }
}

/// The sum of two differences, when its sign follows from theirs (both the same sign, or one of them 0).
fn certain_sum(a: i64, b: i64) -> Option<i64> {
    (a.signum() * b.signum() >= 0).then(|| a + b)
}

/// `l div r` or `l mod r` of the typed operators (`op` is `Arith::IntDiv` or `Arith::Mod`) where either side is a counter
/// value: a counter difference of the `Exact` form is read as its number and the pair takes the result type of
/// `ops::div_mod_typed` (a Decimal operand gives a Decimal, al-runner issue 10643); any other form answers as `arith` does.
pub fn arith_typed(op: Arith, l: &Value, r: &Value) -> Result<Value, Signal> {
    match read_exact_pair(l, r) {
        Some((l, r)) if !either_count(&l, &r) => crate::ops::div_mod_typed(op, &l, &r),
        _ => arith(op, l, r),
    }
}

/// `l op r` where either side is a counter value.
pub fn arith(op: Arith, l: &Value, r: &Value) -> Result<Value, Signal> {
    if let Some((l, r)) = read_exact_pair(l, r) {
        return match either_count(&l, &r) {
            true => arith(op, &l, &r),
            false => crate::ops::arith(op, &l, &r),
        };
    }
    let between = assumed_of(l).between(assumed_of(r));
    let what = match op {
        Arith::Add | Arith::Sub => "arithmetic other than the difference of two reads",
        _ => "multiplication or division",
    };
    let neg = |b: i64| if op == Arith::Sub { -b } else { b };
    // The result has the wider of the two types, as AL arithmetic does (Integer, BigInteger, Decimal).
    let ty = ty_of(l).max(ty_of(r));
    let out = match (op, opnd(l), opnd(r)) {
        (Arith::Add | Arith::Sub, Opnd::Read(..) | Opnd::Delta(_) | Opnd::AtLeast(_), Opnd::Zero) => {
            Some(retyped(l, ty))
        }
        (Arith::Add, Opnd::Zero, Opnd::Read(..) | Opnd::Delta(_) | Opnd::AtLeast(_)) => Some(retyped(r, ty)),
        (Arith::Sub, Opnd::Zero, Opnd::Delta(b)) => Some(delta(-b, ty, assumed_of(r))),
        (Arith::Sub, Opnd::Read(a, ca, ea, ha, _), Opnd::Read(b, cb, eb, hb, _))
            if ca == cb && ea == eb && ha == hb && between.is_empty() =>
        {
            Some(number(a - b, ty))
        }
        (Arith::Sub, Opnd::Read(a, ca, ea, ha, _), Opnd::Read(b, cb, eb, hb, _))
            if ca == cb && ea == eb && ha == hb =>
        {
            Some(Value::SqlCount(SqlCount {
                n: a - b,
                form: SqlForm::Exact,
                ty,
                assumed: between,
            }))
        }
        // Across a change whose lower bound alone is pinned: at least the model's difference.
        (Arith::Sub, Opnd::Read(a, ca, ea, _, fa), Opnd::Read(b, cb, eb, hb, _))
            if ca == cb && ea == eb && fa != 0 && fa == hb =>
        {
            Some(Value::SqlCount(SqlCount {
                n: a - b,
                form: SqlForm::AtLeast,
                ty,
                assumed: between,
            }))
        }
        (Arith::Sub, Opnd::Read(a, ca, ea, ..), Opnd::Read(b, cb, eb, ..)) if ca == cb && ea == eb => {
            Some(delta(a - b, ty, between))
        }
        // Across work whose change no test pins (another epoch): a difference of unknown size and sign, which may only be
        // stored, formatted and logged (al-runner issue 6924, a telemetry helper that logs the statements a process ran;
        // corpus:"LT BL Sql Counters" P6924_Counters_FormattedInTelemetryDimension_NoError pins that logging the formatted difference
        // raises no error). Every use that reads it is refused ([`Opnd::Other`]).
        (Arith::Sub, Opnd::Read(a, ca, ..), Opnd::Read(b, cb, ..)) if ca == cb => Some(Value::SqlCount(SqlCount {
            n: a - b,
            form: SqlForm::Unknown,
            ty,
            assumed: between,
        })),
        (Arith::Add | Arith::Sub, Opnd::Delta(a), Opnd::Delta(b)) => {
            certain_sum(a, neg(b)).map(|n| delta(n, ty, assumed_of(l).plus(assumed_of(r))))
        }
        _ => None,
    };
    out.ok_or_else(|| refusal(what))
}

/// The sign of `l - r` where the pins decide it, for an operator that needs the whole order.
fn certain_order(l: &Opnd, r: &Opnd) -> Option<Ordering> {
    match (l, r) {
        (Opnd::Read(a, ca, ea, ..), Opnd::Read(b, cb, eb, ..)) if ca == cb && ea == eb => Some(a.cmp(b)),
        (Opnd::Delta(a), Opnd::Delta(b)) => certain_sum(*a, -*b).map(|d| d.cmp(&0)),
        (Opnd::Delta(a), Opnd::Zero) => Some(a.cmp(&0)),
        (Opnd::Zero, Opnd::Delta(b)) => Some(0.cmp(b)),
        _ => None,
    }
}

/// The order of two values where either is a counter value, for a comparison that needs it whole (`=`, a `case`, a sort).
pub fn order(l: &Value, r: &Value) -> Result<Ordering, Signal> {
    if let Some((l, r)) = read_exact_pair(l, r) {
        return match either_count(&l, &r) {
            true => order(&l, &r),
            false => crate::ops::compare(&l, &r),
        };
    }
    let o = certain_order(&opnd(l), &opnd(r)).ok_or_else(|| refusal("a comparison"))?;
    compared(l, r).mark();
    Ok(o)
}

/// The comparison operators on two values where either is a counter value. `>=` and `<` also answer for a read against 0,
/// which is never negative.
pub fn compare(op: Cmp, l: &Value, r: &Value) -> Result<bool, Signal> {
    if let Some((l, r)) = read_exact_pair(l, r) {
        if either_count(&l, &r) {
            return compare(op, &l, &r);
        }
        let o = crate::ops::compare_operator(&l, &r, !matches!(op, Cmp::Eq | Cmp::Ne))?;
        return Ok(op.holds(o));
    }
    let answer = compare_counts(op, l, r)?;
    compared(l, r).mark();
    Ok(answer)
}

/// [`compare`] where neither side is an exact difference.
fn compare_counts(op: Cmp, l: &Value, r: &Value) -> Result<bool, Signal> {
    let (a, b) = (opnd(l), opnd(r));
    if let Some(o) = certain_order(&a, &b) {
        return Ok(op.holds(o));
    }
    let num = |o: &Opnd| match o {
        Opnd::Zero => Some(0),
        Opnd::Num(k) => Some(*k),
        _ => None,
    };
    match (&a, &b) {
        (Opnd::AtLeast(m), o) if num(o).is_some() => {
            return at_least(op, *m, num(o).unwrap_or(0)).ok_or_else(|| refusal("a comparison"));
        }
        (o, Opnd::AtLeast(m)) if num(o).is_some() => {
            return at_least(op.flipped(), *m, num(o).unwrap_or(0)).ok_or_else(|| refusal("a comparison"));
        }
        _ => {}
    }
    match (&a, &b, op) {
        (Opnd::Read(..), Opnd::Zero, Cmp::Ge) | (Opnd::Zero, Opnd::Read(..), Cmp::Le) => Ok(true),
        (Opnd::Read(..), Opnd::Zero, Cmp::Lt) | (Opnd::Zero, Opnd::Read(..), Cmp::Gt) => Ok(false),
        _ => Err(refusal("a comparison")),
    }
}

/// A comparison operator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Cmp {
    Eq,
    Ne,
    Lt,
    Le,
    Gt,
    Ge,
}

/// `x op k` for an `x` known only to be at least `m`, where that decides it.
fn at_least(op: Cmp, m: i64, k: i64) -> Option<bool> {
    match op {
        Cmp::Gt | Cmp::Ne => (m > k).then_some(true),
        Cmp::Ge => (m >= k).then_some(true),
        Cmp::Lt => (m >= k).then_some(false),
        Cmp::Le | Cmp::Eq => (m > k).then_some(false),
    }
}

impl Cmp {
    /// The operator with its operands swapped: `a op b` is `b op.flipped() a`.
    fn flipped(self) -> Cmp {
        match self {
            Cmp::Lt => Cmp::Gt,
            Cmp::Le => Cmp::Ge,
            Cmp::Gt => Cmp::Lt,
            Cmp::Ge => Cmp::Le,
            o => o,
        }
    }

    fn holds(self, o: Ordering) -> bool {
        match self {
            Cmp::Eq => o == Ordering::Equal,
            Cmp::Ne => o != Ordering::Equal,
            Cmp::Lt => o == Ordering::Less,
            Cmp::Le => o != Ordering::Greater,
            Cmp::Gt => o == Ordering::Greater,
            Cmp::Ge => o != Ordering::Less,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn read_in(n: i64, epoch: u32, chain: u32) -> Value {
        Value::SqlCount(SqlCount {
            n,
            form: SqlForm::Read {
                counter: SqlCounter::Statements,
                epoch,
                chain,
                floor: 0,
            },
            ty: SqlType::BigInteger,
            assumed: Default::default(),
        })
    }

    /// A read whose chain is its number: two reads of one epoch with different numbers know only the sign of the change.
    fn read(n: i64, epoch: u32) -> Value {
        read_in(n, epoch, n as u32)
    }

    #[test]
    fn a_difference_of_two_reads_of_one_chain_is_its_size() {
        assert!(matches!(
            arith(Arith::Sub, &read_in(5, 1, 7), &read_in(2, 1, 7)).unwrap(),
            Value::BigInteger(3)
        ));
        assert!(matches!(
            arith(Arith::Sub, &read_in(5, 1, 7), &read_in(2, 1, 8)).unwrap(),
            Value::SqlCount(_)
        ));
        assert!(matches!(
            arith(Arith::Sub, &read_in(5, 2, 7), &read_in(2, 1, 7)).unwrap(),
            Value::SqlCount(SqlCount {
                form: SqlForm::Unknown,
                ..
            })
        ));
    }

    #[test]
    fn a_difference_across_epochs_takes_no_arithmetic_and_no_comparison() {
        let d = arith(Arith::Sub, &read(3, 2), &read(2, 1)).unwrap();
        assert!(arith(Arith::Add, &d, &Value::Integer(0)).is_err());
        assert!(arith(Arith::Sub, &d, &d).is_err());
        assert!(arith(Arith::Add, &d, &arith(Arith::Sub, &read(3, 1), &read(2, 1)).unwrap()).is_err());
        assert!(compare(Cmp::Ge, &d, &Value::Integer(0)).is_err());
        assert!(compare(Cmp::Eq, &d, &d).is_err());
        assert!(order(&d, &Value::Integer(0)).is_err());
        let other = Value::SqlCount(SqlCount {
            n: 1,
            form: SqlForm::Read {
                counter: SqlCounter::RowsRead,
                epoch: 1,
                chain: 1,
                floor: 0,
            },
            ty: SqlType::BigInteger,
            assumed: Default::default(),
        });
        assert!(arith(Arith::Sub, &read(3, 2), &other).is_err());
    }

    #[test]
    fn a_difference_of_two_reads_of_one_epoch_has_a_certain_sign() {
        let d = arith(Arith::Sub, &read(3, 1), &read(2, 1)).unwrap();
        assert!(compare(Cmp::Gt, &d, &Value::Integer(0)).unwrap());
        assert!(!compare(Cmp::Eq, &d, &Value::BigInteger(0)).unwrap());
        assert!(compare(Cmp::Gt, &read(3, 1), &read(2, 1)).unwrap());
        assert!(compare(Cmp::Gt, &d, &Value::Integer(1)).is_err());
        assert!(compare(Cmp::Eq, &read(3, 2), &read(2, 1)).is_err());
    }

    #[test]
    fn a_sum_of_differences_keeps_a_sign_only_when_they_agree() {
        let up = arith(Arith::Sub, &read(3, 1), &read(2, 1)).unwrap();
        let down = arith(Arith::Sub, &read(2, 1), &read(3, 1)).unwrap();
        let zero = arith(Arith::Sub, &read(2, 1), &read(2, 1)).unwrap();
        assert!(arith(Arith::Add, &up, &up).is_ok());
        assert!(arith(Arith::Add, &up, &down).is_err());
        assert!(compare(Cmp::Gt, &up, &zero).unwrap());
        assert!(compare(Cmp::Lt, &down, &up).unwrap());
        assert!(compare(Cmp::Lt, &up, &up).is_err());
    }

    #[test]
    fn a_read_against_zero_answers_only_not_negative() {
        assert!(compare(Cmp::Ge, &read(0, 1), &Value::Integer(0)).unwrap());
        assert!(!compare(Cmp::Lt, &read(0, 1), &Value::Integer(0)).unwrap());
        assert!(compare(Cmp::Le, &Value::Integer(0), &read(0, 1)).unwrap());
        assert!(compare(Cmp::Gt, &read(0, 1), &Value::Integer(0)).is_err());
        assert!(compare(Cmp::Eq, &read(0, 1), &Value::Integer(0)).is_err());
        assert!(arith(Arith::Add, &read(1, 1), &Value::Integer(1)).is_err());
        assert!(arith(Arith::Mul, &read(1, 1), &Value::Integer(1)).is_err());
    }

    #[test]
    fn a_difference_across_a_lower_bound_answers_only_what_the_bound_decides() {
        let floor = |n: i64, chain: u32, floor: u32| {
            Value::SqlCount(SqlCount {
                n,
                form: SqlForm::Read {
                    counter: SqlCounter::Statements,
                    epoch: 1,
                    chain,
                    floor,
                },
                ty: SqlType::BigInteger,
                assumed: Default::default(),
            })
        };
        let d = arith(Arith::Sub, &floor(7, 9, 4), &read_in(5, 1, 4)).unwrap();
        assert!(compare(Cmp::Gt, &d, &Value::BigInteger(1)).unwrap());
        assert!(compare(Cmp::Ge, &d, &Value::Integer(2)).unwrap());
        assert!(!compare(Cmp::Lt, &d, &Value::Integer(2)).unwrap());
        assert!(compare(Cmp::Lt, &Value::Integer(1), &d).unwrap());
        assert!(compare(Cmp::Le, &d, &Value::Integer(1000)).is_err());
        assert!(compare(Cmp::Gt, &d, &Value::Integer(2)).is_err());
        assert!(compare(Cmp::Eq, &d, &Value::Integer(2)).is_err());
        assert!(arith(Arith::Add, &d, &Value::Integer(1)).is_err());
        // Not from the chain the floor names: only the sign.
        assert!(matches!(
            arith(Arith::Sub, &floor(7, 9, 4), &read_in(5, 1, 3)).unwrap(),
            Value::SqlCount(SqlCount {
                form: SqlForm::Delta,
                ..
            })
        ));
    }

    /// A read of chain 7 whose counter spans `served` methods costed by [`ON_VALUE`]'s assumption.
    fn read_served(n: i64, served: u32) -> Value {
        let mut assumed = SqlAssumed::default();
        for _ in 0..served {
            assumed.note(Assumption::SqlSetupAskReadPermission);
        }
        Value::SqlCount(SqlCount {
            n,
            form: SqlForm::Read {
                counter: SqlCounter::Statements,
                epoch: 1,
                chain: 7,
                floor: 0,
            },
            ty: SqlType::BigInteger,
            assumed,
        })
    }

    // The difference across a served method stays a counter value: taking and storing it marks nothing, a use that reads it
    // marks the assumption (al-runner PR 10286 review round 2, HIGH 1).
    #[test]
    fn a_difference_across_a_served_method_marks_only_where_it_is_read() {
        let marked = || crate::assumptions::take_hits().contains(&Assumption::SqlSetupAskReadPermission);
        crate::assumptions::clear_hits();
        let d = arith(Arith::Sub, &read_served(5, 1), &read_served(4, 0)).unwrap();
        assert!(matches!(
            d,
            Value::SqlCount(SqlCount {
                form: SqlForm::Exact,
                n: 1,
                ..
            })
        ));
        assert!(compare(Cmp::Ge, &read_served(5, 1), &Value::Integer(0)).unwrap());
        assert!(!marked());
        assert!(compare(Cmp::Eq, &d, &Value::Integer(1)).unwrap());
        assert!(marked());
        assert!(matches!(
            arith(Arith::Add, &d, &Value::Integer(1)).unwrap(),
            Value::BigInteger(2)
        ));
        assert!(marked());
        assert!(matches!(read_exact(&d), Some(Value::BigInteger(1))));
        assert!(marked());
        // Two reads after the served method: their difference spans none of it.
        assert!(matches!(
            arith(Arith::Sub, &read_served(6, 1), &read_served(5, 1)).unwrap(),
            Value::BigInteger(1)
        ));
        assert!(compare(Cmp::Gt, &read_served(6, 1), &read_served(5, 1)).unwrap());
        assert!(!marked());
    }
}
