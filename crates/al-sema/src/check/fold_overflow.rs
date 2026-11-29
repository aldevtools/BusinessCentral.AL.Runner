//! AL0371: a product of literals the AL compiler folds at compile time and that overflows there.
//!
//! Judged only in the measured shapes, each the source of a plain assignment:
//! - a product of Integer literals only (`*` alone) that leaves the Integer range at some step, into a BigInteger
//!   (must-not-compile 1444-biginteger-from-integer-literal-product-overflows.al:1, 10);
//! - a Decimal literal times an Integer literal, past the Decimal range, into a Decimal (the assumption
//!   `decimal-literal-product-overflow`, al-runner issue 9520).
//!
//! Sums, differences, quotients, BigInteger literals, a named constant, a signed literal and every other target
//! compile as before.
use super::*;
use al_builtins::assumptions::Assumption;

/// The AL compiler's text (must-not-compile 1444-biginteger-from-integer-literal-product-overflows.al:1).
const OVERFLOWS: &str = "The operation overflows at compile time.";

impl Checker<'_> {
    /// AL0371 for `rhs`, the source of a plain assignment to a `target`.
    pub(crate) fn al_fold_overflow(&mut self, sc: &Scope, rhs: &SyntaxNode, target: &Ty) {
        if rhs.kind() != SyntaxKind::BinExpr || self.ws.is_dependency(sc.oi) {
            return;
        }
        let overflows = match target {
            Ty::BigInteger => integer_product(rhs).is_some_and(|p| p.is_none()),
            Ty::Decimal => decimal_times_integer_overflows(rhs),
            _ => false,
        };
        if overflows {
            if *target == Ty::Decimal {
                let _rests_on = Assumption::DecimalLiteralProductOverflow;
            }
            self.diag(sc, rhs, "AL0371", OVERFLOWS.into());
        }
    }
}

/// The two operands of `node` when it is `<left> * <right>`.
fn product(node: &SyntaxNode) -> Option<(SyntaxNode, SyntaxNode)> {
    if node.kind() != SyntaxKind::BinExpr {
        return None;
    }
    let star = node
        .children_with_tokens()
        .filter_map(|e| e.into_token())
        .any(|t| t.kind() == SyntaxKind::Star);
    let mut ops = node.children();
    match (star, ops.next(), ops.next(), ops.next()) {
        (true, Some(l), Some(r), None) => Some((l, r)),
        _ => None,
    }
}

/// The text of `node` when it is a literal of one token of kind `kind` (unsigned).
pub(super) fn literal_text(node: &SyntaxNode, kind: SyntaxKind) -> Option<String> {
    if node.kind() != SyntaxKind::Literal {
        return None;
    }
    let mut t = ast::significant_green_tokens(node);
    let tok = t.next().filter(|t| t.kind == kind)?;
    t.next().is_none().then(|| tok.text.to_string())
}

/// A product of Integer literals, each in the Integer range, folded left to right as Integer: `Some(Some(v))` when it
/// fits, `Some(None)` when a step leaves the Integer range, `None` when `node` is no such product.
fn integer_product(node: &SyntaxNode) -> Option<Option<i32>> {
    let literal = |n: &SyntaxNode| literal_text(n, SyntaxKind::Integer)?.parse::<i32>().ok();
    if node.kind() == SyntaxKind::Literal {
        return literal(node).map(Some);
    }
    let (l, r) = product(node)?;
    let right = literal(&r)?;
    let left = integer_product(&l)?;
    Some(left.and_then(|a| a.checked_mul(right)))
}

/// Whether `node` is `<Decimal literal> * <Integer literal>` and the product leaves the Decimal range.
fn decimal_times_integer_overflows(node: &SyntaxNode) -> bool {
    let Some((l, r)) = product(node) else { return false };
    let (Some(d), Some(i)) = (
        literal_text(&l, SyntaxKind::Decimal),
        literal_text(&r, SyntaxKind::Integer),
    ) else {
        return false;
    };
    let (Ok(d), Ok(i)) = (d.parse::<rust_decimal::Decimal>(), i.parse::<i32>()) else {
        return false;
    };
    d.checked_mul(rust_decimal::Decimal::from(i)).is_none()
}
