//! The compile errors of a `for` statement: the shapes the must-not-compile corpus pins, and no other.
//!
//! Entry point: `al_for_loop`.
use super::*;
use al_syntax::ast::NodeText;

impl<'a> Checker<'a> {
    /// `kids` are the loop variable, the start and the end of a `for` statement, each with its type. Judged for `to`
    /// loops in the workspace whose loop variable is a local of the routine's var section, outside a `with`:
    ///
    /// - a Text without a length is AL0136 with two one-character literals (corpus must-not-compile 3803) or two
    ///   integer literals (0288) as bounds;
    /// - a Char with an empty start literal and a one-character end literal (3802), or a one-character start literal
    ///   and a two-character end literal (3801), is AL0122 at the literal that is no Char.
    ///
    /// Every other loop variable (global, parameter, return value, field, element), type, bound and `downto` is not
    /// judged. A literal of one character is one inside the Basic Multilingual Plane.
    pub(crate) fn al_for_loop(&mut self, sc: &Scope, node: &SyntaxNode, kids: &[(SyntaxNode, Ty)]) {
        let [(var, var_ty), (from, _), (to, _)] = kids else {
            return;
        };
        let downto = al_syntax::ast::significant_green_tokens(node).any(|t| t.text().eq_ignore_ascii_case("downto"));
        if downto || !sc.withs.is_empty() || self.ws.is_dependency(sc.oi) || !is_local_variable(var) {
            return;
        }
        match var_ty {
            Ty::Text(None) => {
                let characters = bmp_char(from) && bmp_char(to);
                let integers = integer_literal(from) && integer_literal(to);
                if characters || integers {
                    self.diag(
                        sc,
                        var,
                        "AL0136",
                        "The loop variable in a 'for' statement must be a numeric type".to_string(),
                    );
                }
            }
            Ty::Char => {
                let wrong = if string_literal(from).is_some_and(|t| t.is_empty()) && bmp_char(to) {
                    from
                } else if bmp_char(from) && string_literal(to).is_some_and(|t| t.chars().count() == 2) {
                    to
                } else {
                    return;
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

/// Whether `node` is a bare name that the var section of its routine or trigger declares.
fn is_local_variable(node: &SyntaxNode) -> bool {
    if node.kind() != SyntaxKind::NameRef {
        return false;
    }
    let name = al_syntax::ast::unquote_ident(node.text_string().trim()).to_lowercase();
    std::iter::successors(node.parent(), |n| n.parent())
        .find_map(ast::Routine::cast)
        .is_some_and(|r| {
            r.local_var_decls()
                .any(|v| v.names().iter().any(|n| n.to_lowercase() == name))
        })
}

/// The value of a text literal, else `None`.
fn string_literal(node: &SyntaxNode) -> Option<String> {
    if node.kind() != SyntaxKind::Literal {
        return None;
    }
    let token = al_syntax::ast::significant_green_tokens(node).find(|t| t.kind() == SyntaxKind::StringLit)?;
    Some(al_syntax::ast::string_lit_text(token.text()))
}

fn bmp_char(node: &SyntaxNode) -> bool {
    one_char_literal(node) && string_literal(node).is_some_and(|t| t.chars().all(|c| u32::from(c) <= 0xFFFF))
}

fn integer_literal(node: &SyntaxNode) -> bool {
    node.kind() == SyntaxKind::Literal && matches!(literal_ty(node), Ty::Integer)
}
