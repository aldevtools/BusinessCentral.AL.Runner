//! The compile errors of a `for` statement: the shapes the must-not-compile corpus pins, and no other.
//!
//! Entry point: `al_for_loop`.
use super::*;

impl<'a> Checker<'a> {
    /// `kids` are the loop variable, the start and the end of a `for` statement, each with its type. Judged for `to`
    /// loops whose loop variable is a plain name, in the workspace:
    ///
    /// - a Text without a length is AL0136, whatever the bounds (corpus must-not-compile 3803: one-character literals;
    ///   0288: integers);
    /// - a Char with an empty start literal and a one-character end literal (3802), or a one-character start literal
    ///   and a longer end literal (3801), is AL0122 at the literal that is no Char.
    ///
    /// Every other loop variable type, bound and `downto` is not judged.
    pub(crate) fn al_for_loop(&mut self, sc: &Scope, node: &SyntaxNode, kids: &[(SyntaxNode, Ty)]) {
        let [(var, var_ty), (from, _), (to, _)] = kids else {
            return;
        };
        let downto = al_syntax::ast::significant_green_tokens(node).any(|t| t.text().eq_ignore_ascii_case("downto"));
        if downto || var.kind() != SyntaxKind::NameRef || self.ws.is_dependency(sc.oi) {
            return;
        }
        match var_ty {
            Ty::Text(None) => self.diag(
                sc,
                var,
                "AL0136",
                "The loop variable in a 'for' statement must be a numeric type".to_string(),
            ),
            Ty::Char => {
                let wrong = match (string_literal_len(from), string_literal_len(to)) {
                    (Some(0), Some(1)) => from,
                    (Some(1), Some(2..)) => to,
                    _ => return,
                };
                self.diag(
                    sc,
                    wrong,
                    "AL0122",
                    "Cannot implicitly convert type 'Text' to 'Char'".to_string(),
                );
            }
            _ => {}
        }
    }
}

/// The number of characters of a text literal, else `None`.
fn string_literal_len(node: &SyntaxNode) -> Option<usize> {
    if node.kind() != SyntaxKind::Literal {
        return None;
    }
    let token = al_syntax::ast::significant_green_tokens(node).find(|t| t.kind() == SyntaxKind::StringLit)?;
    Some(al_syntax::ast::string_lit_text(token.text()).chars().count())
}
