//! A number this runtime does not know: the byte size of a placeholder report output and every number computed from it
//! ([`Value::PlaceholderSize`], al-runner issue 11423). The one owner of which operations keep such a number unknown and which
//! refuse; every arithmetic, conversion, comparison and builtin site asks it.
//!
//! It carries only what is certain: the two ends of a range that holds every value Business Central could have ([`size`] says
//! where the first range comes from). An operation runs on the ends (`ends_of`): all of them give a number, then every value
//! between them does, because the operations served here are monotone in each operand and rounding a result keeps the order. One
//! end that raises (an overflow, a zero divisor) means that Business Central could raise too, and the operation refuses.
//!
//! The length of a stream is the one size that is not carried on ([`only_compared`]): every operation here refuses it.
//!
//! What sees the number refuses: a comparison its range does not decide ([`order`], [`compare`]), a computed number in a record field, a
//! control, a file, a message (`placeholder_output::size_guard`, `size_read`). A comparison without an answer decides a branch only
//! when each branch just assigns variables (al-vm `exec/open_branch.rs`); [`either`] is the value such a variable has afterwards.

use std::cmp::Ordering;
use std::rc::Rc;
use std::sync::Arc;

use rust_decimal::Decimal;
use rust_decimal::prelude::ToPrimitive;

use crate::native::{Ctx, Signal};
use crate::ops::{self, Arith};
use crate::placeholder_output::{is_size_text, size_refusal, size_text};
use crate::sqlcount::Cmp;
use crate::value::{RtType, SqlType, Value};

/// The facts of one unknown number.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct UnknownNumber {
    /// The mark of the placeholder output it was read or computed from (`placeholder_output::mark`).
    pub mark: Arc<str>,
    /// The number type of the slot or the result that holds it.
    pub ty: SqlType,
    /// No value Business Central could have is less than `low` or greater than `high`.
    low: Decimal,
    high: Decimal,
    /// Whether every value in the range is certainly whole. Only then does it go into an Integer or a BigInteger: BC raises on a
    /// fraction (`conv/engine.rs`).
    whole: bool,
    /// Whether it was computed from a size: a record field takes the size itself and no computed number.
    pub computed: bool,
    /// Whether it is the length of a stream ([`only_compared`]). `high` is then no bound of a comparison, only of a slot that holds it.
    only_compared: bool,
    /// The read or the computation it comes from. A copy keeps it, also in a slot of another number type ([`same_number`]).
    origin: Rc<()>,
}

impl UnknownNumber {
    /// The two ends as values of the number's type.
    fn ends(&self) -> [Value; 2] {
        [self.low, self.high].map(|n| match self.ty {
            SqlType::Integer => Value::Integer(n.to_i32().expect("an Integer end")),
            SqlType::BigInteger => Value::BigInteger(n.to_i64().expect("a BigInteger end")),
            SqlType::Decimal => Value::Decimal(n),
        })
    }
}

/// The byte size of the placeholder `mark` (`Blob.Length`, `File.Len`): at least 1, because BC's rendering is not empty
/// (corpus:"LT AM Report Output Tests"/Probe), and at most 2,147,483,647, because both methods return an Integer. So a computation on the size
/// that cannot overflow at the upper end cannot overflow. `ty` is the type of the method that asks: the length of a
/// stream on the same content is a BigInteger, and [`only_compared`]. `low`: the least size, 1 for a placeholder and more for a stored
/// Blob (`placeholder_output::stored_size_at_least`).
pub fn size(mark: &Arc<str>, ty: SqlType, low: i32, only_compared: bool) -> Value {
    Value::PlaceholderSize(Rc::new(UnknownNumber {
        mark: mark.clone(),
        ty,
        low: Decimal::from(low),
        high: Decimal::from(i32::MAX),
        whole: true,
        computed: false,
        only_compared,
        origin: Rc::default(),
    }))
}

/// A number computed from a size of `mark`.
fn computed(mark: &Arc<str>, ty: SqlType, (low, high): (Decimal, Decimal), whole: bool) -> Value {
    Value::PlaceholderSize(Rc::new(UnknownNumber {
        mark: mark.clone(),
        ty,
        low,
        high,
        whole,
        computed: true,
        only_compared: false,
        origin: Rc::default(),
    }))
}

/// Whether `v` is the length of a stream (`InStream.Length`), which is not carried on as unknown: a slot holds it, a comparison
/// that "at least 1" decides or with a copy of itself answers, and every computation and undecided branch refuses (ADR-040
/// amendment 2026-12-23).
pub fn only_compared(v: &Value) -> bool {
    matches!(v, Value::PlaceholderSize(n) if n.only_compared)
}

fn mark_of(v: &Value) -> Option<&Arc<str>> {
    match v {
        Value::PlaceholderSize(n) => Some(&n.mark),
        _ => None,
    }
}

/// The values an operation runs on for operand `v`: both ends of an unknown number, any other value itself.
fn ends_of(v: &Value) -> [Value; 2] {
    match v {
        Value::PlaceholderSize(n) => n.ends(),
        v => [v.clone(), v.clone()],
    }
}

fn number(v: &Value) -> Option<(SqlType, Decimal)> {
    match v {
        Value::Integer(n) => Some((SqlType::Integer, Decimal::from(*n))),
        Value::BigInteger(n) => Some((SqlType::BigInteger, Decimal::from(*n))),
        Value::Decimal(n) => Some((SqlType::Decimal, *n)),
        _ => None,
    }
}

/// Whether every value `v` can have is certainly whole.
fn whole(v: &Value) -> bool {
    match v {
        Value::PlaceholderSize(n) => n.whole,
        v => number(v).is_some_and(|(_, n)| n.fract().is_zero()),
    }
}

/// The unknown number between the smallest and the largest of `results`; `None` when one of them raised or refused, or when
/// they are not numbers of one type. `whole`: whether every value between them is certainly whole.
fn between(mark: &Arc<str>, whole: bool, results: impl IntoIterator<Item = Result<Value, Signal>>) -> Option<Value> {
    let numbers: Option<Vec<_>> = results.into_iter().map(|r| number(&r.ok()?)).collect();
    let numbers = numbers?;
    let ty = numbers.first()?.0;
    if numbers.iter().any(|(t, _)| *t != ty) {
        return None;
    }
    let low = numbers.iter().map(|(_, n)| *n).min()?;
    let high = numbers.iter().map(|(_, n)| *n).max()?;
    Some(computed(mark, ty, (low, high), whole))
}

/// `l op r` where either is unknown.
pub fn arith(op: Arith, l: &Value, r: &Value) -> Result<Value, Signal> {
    let mark = mark_of(l)
        .or(mark_of(r))
        .expect("arith is called with an unknown number");
    let refused = || size_refusal(mark, "arithmetic");
    if only_compared(l) || only_compared(r) {
        return Err(refused());
    }
    // A quotient by an unknown number is not monotone where the divisor can be 0, and `mod` never is.
    if matches!(op, Arith::Div | Arith::IntDiv | Arith::Mod) && mark_of(r).is_some() {
        return Err(refused());
    }
    let (left, right) = (ends_of(l), ends_of(r));
    let corners = left
        .iter()
        .flat_map(|a| right.iter().map(move |b| ops::arith(op, a, b)));
    // A quotient can have a fraction, `div` cuts it off, and the other operators keep two whole numbers whole.
    let kept_whole = match op {
        Arith::Div => false,
        Arith::IntDiv => true,
        _ => whole(l) && whole(r),
    };
    let result = between(mark, kept_whole, corners).ok_or_else(refused)?;
    match (op, l, &result) {
        (Arith::Mod, Value::PlaceholderSize(n), Value::PlaceholderSize(ends)) => {
            // The remainder has the sign of the dividend and is not greater than the dividend or the divisor.
            let divisor = number(r).ok_or_else(refused)?.1.abs();
            let most = divisor.min(n.low.abs().max(n.high.abs()));
            let low = if n.low < Decimal::ZERO { -most } else { Decimal::ZERO };
            let high = if n.high > Decimal::ZERO { most } else { Decimal::ZERO };
            Ok(computed(mark, ends.ty, (low, high), ends.whole))
        }
        _ => Ok(result),
    }
}

/// `v` held in a slot of type `t`: a number type keeps it with the slot's type. A Variant keeps the size itself (`Value::is_kind`
/// answers its type) and no computed number; any other type would read it.
pub fn convert(v: Value, t: &RtType) -> Result<Value, Signal> {
    let Value::PlaceholderSize(n) = &v else {
        return Ok(v);
    };
    let to_whole = match t {
        RtType::Variant if !n.computed => return Ok(v),
        RtType::Variant => return Err(size_refusal(&n.mark, "storing in a Variant a number computed from")),
        RtType::Integer | RtType::BigInteger => true,
        RtType::Decimal => false,
        _ => return Err(size_refusal(&n.mark, "a conversion to another type")),
    };
    // The ends say nothing about a fraction between them.
    if to_whole && !n.whole {
        return Err(size_refusal(
            &n.mark,
            "a conversion to a whole number of a value computed, maybe with a fraction, from",
        ));
    }
    match between(&n.mark, n.whole, n.ends().into_iter().map(|e| ops::convert(e, t))) {
        Some(Value::PlaceholderSize(held)) => Ok(Value::PlaceholderSize(Rc::new(UnknownNumber {
            ty: held.ty,
            low: held.low,
            high: held.high,
            ..(**n).clone()
        }))),
        _ => Err(size_refusal(&n.mark, "a conversion to another number type")),
    }
}

/// Whether `l` and `r` are copies of one unknown number, by the read or computation they come from (ADR-040, accepted 2026-12-24):
/// a second `Length` call on one stream is another number, and so are two renders of one report, which have the same mark. The AL
/// comparison operators ask (`ops::compare_operator`, [`compare`]), and so do a page that compares its row and a `Modify` that
/// compares the record with the stored row (al-vm `hostvalues.rs`, `same_value`). `Record.IsDirty` keeps its refusal (issue 11644).
pub fn same_number(l: &Value, r: &Value) -> bool {
    matches!((l, r), (Value::PlaceholderSize(a), Value::PlaceholderSize(b)) if Rc::ptr_eq(&a.origin, &b.origin))
}

/// The order of `l` and `r` where either is unknown, when it is certain. `None`: it has no answer.
pub fn order(l: &Value, r: &Value) -> Option<Ordering> {
    same_everywhere(l, r, |o| o)
}

/// The answer of `l op r` where either is unknown, when it is certain: a number equals itself ([`same_number`]), else the ranges
/// decide. It answers more than [`order`]: a size of at least 1 is not `< 1`, although it can be equal to 1 or greater.
pub fn compare(op: Cmp, l: &Value, r: &Value) -> Option<bool> {
    if same_number(l, r) {
        return Some(op.holds(Ordering::Equal));
    }
    order(l, r)
        .map(|o| op.holds(o))
        .or_else(|| same_everywhere(l, r, |o| op.holds(o)))
}

/// What `answer` gives for the order of `l` and `r`, when it gives the same for every order the two can have: from that of the
/// smallest `l` against the greatest `r` to that of the greatest `l` against the smallest `r`. `None` also when neither is unknown.
fn same_everywhere<T: PartialEq>(l: &Value, r: &Value, answer: impl Fn(Ordering) -> T) -> Option<T> {
    mark_of(l).or(mark_of(r))?;
    let [l_low, l_high] = ends_of(l).map(|e| number(&e).map(|(_, n)| n));
    let [r_low, r_high] = ends_of(r).map(|e| number(&e).map(|(_, n)| n));
    let (mut least, mut most) = (l_low?.cmp(&r_high?), l_high?.cmp(&r_low?));
    // Nobody measured how long a stream can be.
    if only_compared(r) {
        least = Ordering::Less;
    }
    if only_compared(l) {
        most = Ordering::Greater;
    }
    let possible = least..=most;
    let orders = [Ordering::Less, Ordering::Equal, Ordering::Greater];
    let mut answers = orders.into_iter().filter(|o| possible.contains(o)).map(answer);
    let first = answers.next()?;
    answers.all(|a| a == first).then_some(first)
}

/// Whether a comparison of `l` with `r` fails only because one of them is unknown: a number, or a text made of one.
pub fn undecided(l: &Value, r: &Value) -> Option<Arc<str>> {
    let text = || (is_size_text(l) || is_size_text(r)).then(|| Arc::from("a placeholder output"));
    mark_of(l).or(mark_of(r)).cloned().or_else(text)
}

/// The value a variable has after a branch nobody can decide: `values` are the ones it can have. Numbers give an unknown number
/// between them, texts the unknown text; `None` for any other value, which has no unknown form, and for the length of a stream.
pub fn either(mark: &Arc<str>, values: &[Value]) -> Option<Value> {
    if values.iter().any(only_compared) {
        return None;
    }
    if values.iter().all(|v| matches!(v, Value::Text(_))) {
        return size_text(mark, "").ok();
    }
    between(mark, values.iter().all(whole), values.iter().flat_map(ends_of).map(Ok))
}

/// The answer of a builtin (`name`) given an unknown number or a text made of one, where the answer is unknown too; `None` for every
/// other builtin or argument, which `placeholder_output::size_guard` refuses.
pub fn builtin(ctx: &mut dyn Ctx, name: &str, args: &[Value]) -> Option<Value> {
    let first = args.first()?;
    if name == "System.Format#1" && args.len() == 1 && is_size_text(first) {
        return Some(first.clone());
    }
    let Value::PlaceholderSize(n) = first else {
        return None;
    };
    if n.only_compared || args[1..].iter().any(|a| undecided(a, a).is_some()) {
        return None;
    }
    let native = crate::native::lookup(name)?;
    let mut at = |e: Value| {
        let mut args = args.to_vec();
        args[0] = e;
        native(ctx, None, &mut args)
    };
    match name {
        // Rounding to a whole precision gives a whole number; so does the default precision of a whole number.
        "System.Round#1" => {
            let kept_whole = match args.get(1) {
                Some(p) => number(p).is_some_and(|(_, p)| p >= Decimal::ONE && p.fract().is_zero()),
                None => n.whole,
            };
            between(&n.mark, kept_whole, n.ends().map(&mut at))
        }
        "System.Abs#1" => {
            // Between the ends the sign can change: then 0 is the least.
            let crosses = n.low < Decimal::ZERO && n.high > Decimal::ZERO;
            let zero = crosses.then(|| ops::arith(Arith::Sub, &n.ends()[0], &n.ends()[0]));
            between(&n.mark, n.whole, n.ends().map(&mut at).into_iter().chain(zero))
        }
        // Monotone for a base that is not negative. A double gives the power of a fraction or a negative exponent, so an end can be
        // off in its last digits: the range is a thousandth wider on both sides.
        "System.Power#1" if n.low >= Decimal::ZERO => {
            let thousandth = |by: i64| Value::Decimal(Decimal::new(by, 3));
            let [low, high] = n.ends().map(&mut at);
            let (a, b) = (low.ok()?, high.ok()?);
            let wider = [&a, &b]
                .into_iter()
                .flat_map(|v| [999, 1001].map(|by| ops::arith(Arith::Mul, v, &thousandth(by))));
            between(&n.mark, false, wider)
        }
        // Both ends have a text in this format, so the format itself is accepted.
        "System.Format#1" | "System.Format#2" => {
            n.ends().map(&mut at).into_iter().collect::<Result<Vec<_>, _>>().ok()?;
            size_text(&n.mark, "").ok()
        }
        _ => None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const ALL: [Cmp; 6] = [Cmp::Eq, Cmp::Ne, Cmp::Lt, Cmp::Le, Cmp::Gt, Cmp::Ge];

    fn answers(l: &Value, r: &Value) -> [Option<bool>; 6] {
        ALL.map(|op| compare(op, l, r))
    }

    fn a_size(stream: bool) -> Value {
        let ty = if stream { SqlType::BigInteger } else { SqlType::Integer };
        size(&Arc::from("mark"), ty, 1, stream)
    }

    #[test]
    fn an_unknown_number_equals_itself_and_no_other_one_of_the_same_report() {
        for stream in [false, true] {
            let n = a_size(stream);
            assert!(same_number(&n, &n.clone()) && !same_number(&n, &a_size(stream)));
            assert_eq!(order(&n, &n.clone()), None);
            assert_eq!(
                answers(&n, &n.clone()),
                [true, false, false, true, false, true].map(Some)
            );
            assert_eq!(order(&n, &a_size(stream)), None);
            assert_eq!(answers(&n, &a_size(stream)), [None; 6]);
            // A copy in a slot of another number type is still a copy; a number computed from it is another one.
            for t in [RtType::Integer, RtType::BigInteger, RtType::Decimal] {
                let copy = convert(n.clone(), &t).expect("a whole number fits");
                assert_eq!(
                    answers(&n, &copy),
                    [true, false, false, true, false, true].map(Some),
                    "{t:?}"
                );
                assert!(!same_number(
                    &copy,
                    &convert(a_size(stream), &t).expect("a whole number fits")
                ));
            }
        }
    }

    #[test]
    fn the_range_answers_what_it_decides() {
        for stream in [false, true] {
            let n = a_size(stream);
            // 0 and less: greater, by every operator.
            for k in [0, -5] {
                let k = Value::Integer(k);
                assert_eq!(answers(&n, &k), [false, true, false, false, true, true].map(Some));
                assert_eq!(answers(&k, &n), [false, true, true, true, false, false].map(Some));
            }
            // 1 can be the size itself: only `< 1` and `>= 1` are certain.
            let one = Value::Integer(1);
            assert_eq!(order(&n, &one), None);
            assert_eq!(answers(&n, &one), [None, None, Some(false), None, None, Some(true)]);
            assert_eq!(answers(&one, &n), [None, None, None, Some(true), Some(false), None]);
            // A number inside the range, and a text, have no answer.
            assert_eq!(answers(&n, &Value::Integer(1000)), [None; 6]);
            assert_eq!(answers(&n, &Value::Text("1".into())), [None; 6]);
            // The greatest Integer: `Blob.Length` returns an Integer, the length of a stream is a BigInteger without a known end.
            let most = Value::Integer(i32::MAX);
            let certain = |answer| (!stream).then_some(answer);
            assert_eq!(
                answers(&n, &most),
                [None, None, None, certain(true), certain(false), None]
            );
            assert_eq!(
                answers(&most, &n),
                [None, None, certain(false), None, None, certain(true)]
            );
            let beyond = Value::BigInteger(3_000_000_000);
            assert_eq!(
                answers(&n, &beyond),
                [false, true, true, true, false, false].map(certain)
            );
        }
    }
}
