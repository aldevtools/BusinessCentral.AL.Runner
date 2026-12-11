//! The result type of `div` and `mod`, and which operand pairs the typed operators carry. Entry points: `result_ty`,
//! `typed_route`.
//!
//! BC types `a div b` and `a mod b` from the two operand types (al-runner issue 10643). Measured over every pair of
//! Integer, BigInteger, Decimal, Char, Byte, Option, Enum and Duration operands and the literals `7`, `7L` and `7.0`, on
//! every measured major (corpus pull request `probe-10643-div-mod-type-matrix`, pull request 2110, tests/al-language/types/operators-expressions/
//! div-mod-result-type/Div*.al and Mod*.al, assumption `div-mod-result-type`); Char, Byte, Option and Enum act as Integer:
//! - `div`: Decimal if an operand is Decimal; else BigInteger if both are Durations; else Decimal if one is a Duration; else
//!   BigInteger if an operand is BigInteger; else Integer.
//! - `mod`: Decimal if an operand is Decimal; else BigInteger if an operand is BigInteger or a Duration; else Integer.
//!
//! An Enum next to a BigInteger, a Decimal or a Duration does not compile on BC (AL0175: the must-not-compile cases 5300 and
//! 5301 of that pull request); `al_div_mod_enum` reports it for the workspace. Such a pair, and a pair with an operand of another type (Date, Time, DateTime, Boolean, a
//! Variant, ...) is not measured: `result_ty` answers `None` and the callers keep main's answer.
use super::{Checker, Scope};
use crate::types::Ty;
use al_builtins::assumptions::Assumption;
use al_syntax::SyntaxNode;

#[derive(Clone, Copy, PartialEq, Eq)]
enum Operand {
    Integer,
    BigInteger,
    Decimal,
    Duration,
}

fn operand(t: &Ty) -> Option<Operand> {
    match t {
        Ty::Integer | Ty::Char | Ty::Byte | Ty::Option(_) | Ty::Enum(_) => Some(Operand::Integer),
        Ty::BigInteger => Some(Operand::BigInteger),
        Ty::Decimal => Some(Operand::Decimal),
        Ty::Duration => Some(Operand::Duration),
        _ => None,
    }
}

/// The operands as the rule reads them, for a measured pair of `op` (`div` or `mod`); `None` for any other.
fn measured(op: &str, l: &Ty, r: &Ty) -> Option<(Operand, Operand)> {
    if !matches!(op, "div" | "mod") {
        return None;
    }
    let (a, b) = (operand(l)?, operand(r)?);
    enum_pair_compiles(l, r, a, b).then_some((a, b))
}

/// Whether the operands compile: an Enum only beside an Integer-like operand (BigInteger, Decimal and Duration give AL0175).
fn enum_pair_compiles(l: &Ty, r: &Ty, a: Operand, b: Operand) -> bool {
    let beside_integer = |e: &Ty, other: Operand| !matches!(e, Ty::Enum(_)) || other == Operand::Integer;
    beside_integer(l, b) && beside_integer(r, a)
}

impl Checker<'_> {
    /// AL0175 for the binary expression `node`, `l op r`, when it is `div` or `mod` of an Enum beside a BigInteger, a Decimal
    /// or a Duration, variable or literal, on either side (must-not-compile 5300 and 5301 on corpus pull request 2110). Only
    /// the workspace is judged. The pair has no run result, so no flagged-pass mark.
    pub(crate) fn al_div_mod_enum(&mut self, sc: &Scope, node: &SyntaxNode, op: &str, l: &Ty, r: &Ty) {
        let _rests_on = Assumption::DivModResultType;
        let wide_enum = matches!(op, "div" | "mod")
            && operand(l)
                .zip(operand(r))
                .is_some_and(|(a, b)| !enum_pair_compiles(l, r, a, b));
        if wide_enum && !self.ws.is_dependency(sc.oi) {
            self.diag(
                sc,
                node,
                "AL0175",
                format!("Operator '{op}' cannot be applied to operands of type '{l}' and '{r}'"),
            );
        }
    }
}

/// The type of `l op r` for `op` `div` or `mod` of a measured pair; `None` for any other pair.
pub(crate) fn result_ty(op: &str, l: &Ty, r: &Ty) -> Option<Ty> {
    use Operand::*;
    let (a, b) = measured(op, l, r)?;
    let either = |k: Operand| a == k || b == k;
    Some(if either(Decimal) {
        Ty::Decimal
    } else if op == "mod" {
        if either(BigInteger) || either(Duration) {
            Ty::BigInteger
        } else {
            Ty::Integer
        }
    } else if a == Duration && b == Duration {
        Ty::BigInteger
    } else if either(Duration) {
        Ty::Decimal
    } else if either(BigInteger) {
        Ty::BigInteger
    } else {
        Ty::Integer
    })
}

/// Whether `l op r` is a measured pair that the typed operators carry: `div` with a Decimal operand, a Duration next to an
/// operand other than an Integer, a BigInteger or an Option on its right, and an Enum next to a Char or a Byte.
/// These are the pairs where the general operators answer another type or refuse
/// (`ops::arith`); every other measured pair they answer as the rule says, and keeps its path and its clean passes.
pub(crate) fn typed_route(op: &str, l: &Ty, r: &Ty) -> bool {
    use Operand::*;
    let Some((a, b)) = measured(op, l, r) else {
        return false;
    };
    let enum_and_char_or_byte = |e: &Ty, c: &Ty| matches!(e, Ty::Enum(_)) && matches!(c, Ty::Char | Ty::Byte);
    let decimal_div = op == "div" && (a == Decimal || b == Decimal);
    let duration_left_by_whole = a == Duration && matches!(r, Ty::Integer | Ty::BigInteger | Ty::Option(_));
    let one_duration = (a == Duration) != (b == Duration);
    decimal_div
        || (one_duration && !duration_left_by_whole)
        || enum_and_char_or_byte(l, r)
        || enum_and_char_or_byte(r, l)
}

/// Whether the `div` expression `n` (`kids`: its two operands) is the shape two clean corpus cases pin by the `Format` text,
/// so its lowering carries no mark: the only argument of `Format`, a Decimal local variable or Decimal literal (also negated)
/// divided by an Integer or Decimal literal (corpus:"LT ScT Dec Arith"/Decimal_DivModTruncation `Format(D div 2)`,
/// `Format(D div 0.5)`, ScT70058.al:197-203; corpus:"LT Binary Risky"/P195_Binary_DecimalDivMod, ExpressionBinaryRisky.al:20, `Format(D div 2)`,
/// `Format(7.9 div 2)`, `Format(-7.9 div 2)`). The Variant, field, parameter and call result sinks keep the mark.
impl crate::lower::Lowerer<'_> {
    /// Whether the builtin argument `a` is `Dec div X` with a Decimal operand (parentheses looked through): the expression whose
    /// value main kept an Integer and the typed operators make a Decimal. Its Integer parameter converts it as a checked cast,
    /// the way BC takes a Decimal argument for an Integer parameter (corpus:"COL List Index Types"/List_DecimalExpressionAsIndex),
    /// so a reader of Integer kinds (`Format` length, `RecordRef.Field`, `CopyStream` count, ...) sees the value main gave.
    pub(crate) fn is_decimal_div(&self, a: &SyntaxNode) -> bool {
        use al_syntax::SyntaxKind::{BinExpr, ParenExpr};
        let mut n = a.clone();
        while n.kind() == ParenExpr && n.children().count() == 1 {
            n = n.children().next().expect("one child");
        }
        let kids: Vec<_> = n.children().collect();
        n.kind() == BinExpr
            && kids.len() == 2
            && crate::lower::sig_tokens(&n)
                .first()
                .is_some_and(|t| t.text().eq_ignore_ascii_case("div"))
            && (*self.ty_ref(&kids[0]) == Ty::Decimal || *self.ty_ref(&kids[1]) == Ty::Decimal)
            && typed_route("div", self.ty_ref(&kids[0]), self.ty_ref(&kids[1]))
    }

    pub(crate) fn div_pinned_by_format_text(&self, n: &SyntaxNode, op: &str, kids: &[SyntaxNode]) -> bool {
        use al_syntax::SyntaxKind::{ArgList, CallExpr, Literal, NameRef, PrefixExpr};
        let literal = |k: &SyntaxNode| match k.kind() {
            Literal => true,
            PrefixExpr => k.children().count() == 1 && k.children().all(|c| c.kind() == Literal),
            _ => false,
        };
        let local_var = |k: &SyntaxNode| k.kind() == NameRef && matches!(self.res(k), Some(super::Res::Local(_)));
        let call = n
            .parent()
            .filter(|a| a.kind() == ArgList && a.children().count() == 1)
            .and_then(|a| a.parent())
            .filter(|c| c.kind() == CallExpr);
        op == "div"
            && kids.len() == 2
            && call.is_some_and(|c| matches!(self.res(&c), Some(super::Res::Builtin(id)) if id == "System.Format#1"))
            && *self.ty_ref(&kids[0]) == Ty::Decimal
            && (local_var(&kids[0]) || literal(&kids[0]))
            && matches!(self.ty_ref(&kids[1]), Ty::Integer | Ty::Decimal)
            && literal(&kids[1])
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn en() -> Ty {
        Ty::Enum("E".into())
    }

    #[test]
    fn result_type_follows_the_measured_rule() {
        let cases = [
            ("div", Ty::Decimal, Ty::Integer, Ty::Decimal),
            ("div", Ty::Integer, Ty::Decimal, Ty::Decimal),
            ("div", Ty::Duration, Ty::Duration, Ty::BigInteger),
            ("div", Ty::Duration, Ty::Integer, Ty::Decimal),
            ("div", Ty::Integer, Ty::Duration, Ty::Decimal),
            ("div", Ty::BigInteger, Ty::Char, Ty::BigInteger),
            ("div", Ty::Byte, Ty::Option(vec![]), Ty::Integer),
            ("div", en(), Ty::Char, Ty::Integer),
            ("mod", Ty::Duration, Ty::Duration, Ty::BigInteger),
            ("mod", Ty::Integer, Ty::Duration, Ty::BigInteger),
            ("mod", Ty::Duration, Ty::Decimal, Ty::Decimal),
            ("mod", Ty::BigInteger, Ty::Integer, Ty::BigInteger),
            ("mod", Ty::Integer, Ty::Integer, Ty::Integer),
        ];
        for (op, l, r, want) in cases {
            assert_eq!(result_ty(op, &l, &r), Some(want), "{l:?} {op} {r:?}");
        }
    }

    #[test]
    fn unmeasured_operands_keep_main() {
        for other in [
            Ty::Date,
            Ty::Time,
            Ty::DateTime,
            Ty::Boolean,
            Ty::Variant,
            Ty::Text(None),
        ] {
            for op in ["div", "mod"] {
                assert_eq!(result_ty(op, &other, &Ty::Integer), None, "{other:?} {op} Integer");
                assert_eq!(result_ty(op, &Ty::Decimal, &other), None, "Decimal {op} {other:?}");
                assert!(!typed_route(op, &other, &Ty::Decimal));
                assert!(!typed_route(op, &Ty::Duration, &other));
            }
        }
        // An Enum beside a BigInteger, a Decimal or a Duration does not compile on BC.
        for other in [Ty::BigInteger, Ty::Decimal, Ty::Duration] {
            assert_eq!(result_ty("div", &en(), &other), None);
            assert_eq!(result_ty("mod", &other, &en()), None);
            assert!(!typed_route("div", &en(), &other));
        }
        // Other operators are not this rule's.
        assert_eq!(result_ty("+", &Ty::Decimal, &Ty::Integer), None);
        assert!(!typed_route("/", &Ty::Decimal, &Ty::Integer));
    }

    #[test]
    fn typed_route_is_where_the_general_operators_differ() {
        // Routed: main answers another type or refuses.
        for (op, l, r) in [
            ("div", Ty::Decimal, Ty::Integer),
            ("div", Ty::Integer, Ty::Decimal),
            ("div", Ty::Duration, Ty::Decimal),
            ("div", Ty::Integer, Ty::Duration),
            ("mod", Ty::BigInteger, Ty::Duration),
            ("mod", Ty::Duration, Ty::Decimal),
            ("mod", Ty::Duration, Ty::Byte),
            ("div", en(), Ty::Byte),
            ("mod", Ty::Char, en()),
        ] {
            assert!(typed_route(op, &l, &r), "{l:?} {op} {r:?}");
        }
        // Kept: main already answers the measured type.
        for (op, l, r) in [
            ("div", Ty::Integer, Ty::Integer),
            ("div", Ty::BigInteger, Ty::Integer),
            ("div", Ty::Duration, Ty::Duration),
            ("div", Ty::Duration, Ty::Integer),
            ("div", Ty::Duration, Ty::BigInteger),
            ("div", Ty::Duration, Ty::Option(vec![])),
            ("mod", Ty::Decimal, Ty::Integer),
            ("mod", Ty::Decimal, Ty::Decimal),
            ("mod", Ty::Duration, Ty::Integer),
            ("mod", Ty::Duration, Ty::Duration),
            ("mod", en(), Ty::Integer),
        ] {
            assert!(!typed_route(op, &l, &r), "{l:?} {op} {r:?}");
        }
    }
}
