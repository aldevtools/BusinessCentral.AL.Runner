//! Multiline text literals `@'...'` in a property value or an attribute argument (al-runner issue 10185). Their readers read
//! them as plain literals (al-syntax `ast::plain_literals`); only corpus pull request 1892 measures that, so
//! `lower/assemble.rs` puts assumption `verbatim-literal-positions` on `ir::Program::assumes` (marked for every test) when a
//! file of the workspace has one. A Label or TextConst declaration's own literal and properties are not counted here: the
//! lowering marks the reads of such a variable. Entry point: `has_verbatim_literal_in_metadata`.

use super::Workspace;
use al_syntax::{SyntaxKind, SyntaxNode, ast};

impl Workspace {
    /// Whether a property value or an attribute argument of a file of the workspace is a multiline text literal or holds one.
    /// Only a file whose tokens hold such a literal is parsed for it. A file of a lazily read dependency counts once the
    /// compile has parsed it: a file it never parsed has no object a test reaches, so no reader of its properties runs.
    pub fn has_verbatim_literal_in_metadata(&self) -> bool {
        (0..self.files.len()).any(|fi| {
            if self.files[fi].lazy && self.files[fi].green.get().is_none() {
                return false;
            }
            let text = self.text(fi);
            text.contains("@'") && lexes_verbatim_literal(text) && {
                let root = SyntaxNode::new_root(self.green(fi));
                root.descendants_with_tokens().filter_map(|e| e.into_token()).any(|t| {
                    t.kind() == SyntaxKind::StringLit
                        && ast::is_verbatim_lit(t.text())
                        && t.parent_ancestors()
                            .any(|a| matches!(a.kind(), SyntaxKind::Property | SyntaxKind::Attribute))
                        && !t.parent_ancestors().any(|a| a.kind() == SyntaxKind::TypeRef)
                })
            }
        })
    }
}

/// Whether the tokens of `text` hold a multiline text literal (a `@'` inside a literal or a comment is no such token).
fn lexes_verbatim_literal(text: &str) -> bool {
    let mut at = 0usize;
    al_syntax::lex(text).iter().any(|t| {
        let start = at;
        at += t.len as usize;
        t.kind == SyntaxKind::StringLit && text[start..].starts_with("@'")
    })
}
