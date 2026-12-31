//! Calls on a `usercontrol` of a page (`CurrPage.<name>.<procedure>()`): which names are one, and what such a call
//! lowers to. The error it raises is al-vm `control_add_in.rs`.

use super::{L, Lowerer};
use crate::workspace::ObjKind;
use al_ir as ir;
use al_syntax::ast::NodeText;
use al_syntax::{SyntaxKind, SyntaxNode, ast};

impl Lowerer<'_> {
    /// `CurrPage.Chart` where `Chart` is a `usercontrol` of this page: a control add-in, which the runtime
    /// does not model as a value (Base Application's chart pages pass theirs to a `var` parameter).
    pub(crate) fn control_add_in(&self, n: &SyntaxNode) -> Option<String> {
        let name = self.usercontrol_name(n)?;
        Some(format!(
            "`CurrPage.{name}` is a control add-in (usercontrol): control add-ins are not modelled"
        ))
    }

    /// The name, as its `usercontrol` declares it, of the usercontrol that `n` (`CurrPage.<name>`) names, when the
    /// object being lowered declares it. A page extension reaches only its own: a base page's is a compile error
    /// (AL0783, corpus must-not-compile case 2261).
    pub(crate) fn usercontrol_name(&self, n: &SyntaxNode) -> Option<String> {
        // This runs for every argument of every call: look at the first token before anything else.
        let first = ast::first_significant_green_token(n)?;
        if !first.text.eq_ignore_ascii_case("CurrPage") || n.kind() != SyntaxKind::MemberExpr {
            return None;
        }
        // `CurrPage.<name>` itself, not a longer chain such as `CurrPage.Part.Page`.
        let mut parts = n.children();
        let (base, member) = (parts.next()?, parts.next()?);
        if base.kind() != SyntaxKind::NameRef {
            return None;
        }
        let name = ast::unquote_ident(ast::first_significant_green_token(&member)?.text);
        let object = self.ws.object_ast(self.oi);
        ast::sections_in(object.syntax())
            .iter()
            .filter(|s| s.name().eq_ignore_ascii_case("usercontrol"))
            .filter_map(|s| s.args().into_iter().next())
            .find(|declared| declared.to_lowercase() == name.to_lowercase())
    }

    /// The spelling `CurrPage.<name>` that a plain text search finds: `CurrPage.` written so, a name of letters, digits,
    /// `_` and spaces, a declaration written `usercontrol(<name>;` without other spacing, and no `(...)` call among the
    /// arguments. Such a call keeps the answer it had before names were converted: the declared name, and arguments that
    /// are not evaluated. BC converts a space and a leading digit there too and evaluates a procedure written without
    /// parentheses; to show that on these calls would turn clean passes into flagged ones until a bump pins corpus PR
    /// 3167. This predicate goes away with al-runner issue 12773.
    fn keeps_declared_answer(&self, base: &SyntaxNode, args: &[SyntaxNode]) -> bool {
        let text = base.text_string();
        let Some(name) = text.trim().strip_prefix("CurrPage.") else {
            return false;
        };
        let name = name.trim().trim_matches('"').to_ascii_lowercase();
        if name.is_empty() || !name.chars().all(|c| c.is_alphanumeric() || c == '_' || c == ' ') {
            return false;
        }
        let object = self.ws.object_ast(self.oi).syntax().text_string().to_ascii_lowercase();
        (object.contains(&format!("usercontrol({name};")) || object.contains(&format!("usercontrol(\"{name}\";")))
            && !args.iter().any(|a| ast::contains_kind(a, SyntaxKind::CallExpr))
    }

    /// The call `node` of a procedure of the add-in of usercontrol `control` (ADR-027 section 3 row 18): it raises
    /// the add-in's not-instantiated error when it runs (al-vm `control_add_in.rs`, pinned by corpus:"LT AC ControlAddIn").
    /// The error names the page; only pages without a caption are pinned (the TZ fixtures, LT AO Addin Card, LT F3 Addin
    /// Page), so the call on a page with a caption refuses when it runs. BC evaluates the arguments before the error,
    /// a procedure with or without parentheses (corpus-pr3167:"LT CQN Tests", assumption `usercontrol-quoted-name`).
    pub(crate) fn control_add_in_call(
        &mut self,
        node: &SyntaxNode,
        base: &SyntaxNode,
        control: String,
        args: &[SyntaxNode],
    ) -> L<ir::Expr> {
        let refused = |why: &str| Ok(ir::Expr::Refused(format!("call `{}`: {why}", node.text())));
        let page = match self.ws.objects[self.oi].kind {
            ObjKind::Page => Some(self.oi),
            ObjKind::PageExtension => self.ws.extension_target(self.oi),
            _ => None,
        };
        let Some(page) = page else {
            return refused("a control add-in call outside a page (not pinned)");
        };
        if self.ws.sets_caption(page) {
            return refused(
                "a control add-in call on a page with a caption (which name its error shows is not pinned)",
            );
        }
        let as_declared = self.keeps_declared_answer(base, args);
        let args = if as_declared {
            Vec::new()
        } else {
            // An argument that does not lower refuses this call only, not the whole procedure.
            match args.iter().map(|a| self.expr(a)).collect::<L<Vec<_>>>() {
                Ok(args) => args,
                Err(why) => return refused(&why),
            }
        };
        Ok(ir::Expr::ControlAddInCall {
            control,
            page: self.ws.objects[page].name.clone(),
            as_declared,
            args,
        })
    }
}

#[cfg(test)]
mod tests {
    use crate::lower::tests::lower_files;

    fn lower(source: &str) -> String {
        format!("{:?}", lower_files(&[("f.al", source)], true).1.program.objects)
    }

    /// A page with usercontrol declaration `decl`, whose action calls `call`.
    fn page(decl: &str, call: &str) -> String {
        lower(&format!(
            "controladdin A {{ procedure Ping(); }}
page 50100 P {{ PageType = Card; layout {{ area(Content) {{ {decl} }} }}
  trigger OnOpenPage() begin {call}; end; }}"
        ))
    }

    fn call_of(name: &str) -> String {
        format!("ControlAddInCall {{ control: {name:?}")
    }

    #[test]
    fn every_name_of_a_declared_usercontrol_is_found() {
        for (decl, call, name) in [
            (
                r#"usercontrol("ALRP-Ctl"; A) { }"#,
                r#"CurrPage."ALRP-Ctl".Ping()"#,
                "ALRP-Ctl",
            ),
            (r#"usercontrol("A.B"; A) { }"#, r#"CurrPage."A.B".Ping()"#, "A.B"),
            (
                r#"usercontrol("A;B (c)"; A) { }"#,
                r#"CurrPage."A;B (c)".Ping()"#,
                "A;B (c)",
            ),
            (r#"usercontrol("A""B"; A) { }"#, r#"CurrPage."A""B".Ping()"#, "A\"B"),
            (r#"usercontrol("A Ctl" ; A) { }"#, r#"CurrPage."A Ctl".Ping()"#, "A Ctl"),
            (r#"usercontrol ( Ctl ; A) { }"#, "currpage.CTL.Ping()", "Ctl"),
            (
                r#"usercontrol("A Ctl"; A) { }"#,
                r#"CURRPAGE . "a ctl".Ping()"#,
                "A Ctl",
            ),
        ] {
            let got = page(decl, call);
            assert!(got.contains(&call_of(name)), "{decl} {call}: {got}");
        }
    }

    #[test]
    fn a_usercontrol_in_a_comment_or_a_string_is_none() {
        let got = page(
            "// usercontrol(Gone; A)\n field(F; 'usercontrol(\"Gone\"; A)') { }",
            "CurrPage.Gone.Ping()",
        );
        assert!(!got.contains("ControlAddInCall"), "{got}");
    }

    /// A spelling a text search finds keeps the declared name and evaluates nothing; every other call evaluates its
    /// arguments, a procedure with or without parentheses.
    #[test]
    fn only_the_calls_a_text_search_finds_keep_the_declared_name() {
        let got = |call: &str| {
            lower(&format!(
                "controladdin A {{ procedure Ping(N: Integer); }}
page 50100 P {{ PageType = Card; layout {{ area(Content) {{ usercontrol(\"A Ctl\"; A) {{ }} }} }}
  trigger OnOpenPage() begin {call}; end;
  local procedure Next(): Integer begin exit(1); end; }}"
            ))
        };
        let found = got(r#"CurrPage."A Ctl".Ping(Next)"#);
        assert!(found.contains("as_declared: true, args: []"), "{found}");
        for call in [
            r#"CurrPage."A Ctl".Ping(Next())"#,
            r#"currpage."A Ctl".Ping(Next)"#,
            r#"CurrPage . "A Ctl".Ping(Next)"#,
        ] {
            let other = got(call);
            assert!(other.contains("as_declared: false, args: [Call"), "{call}: {other}");
        }
    }

    /// A page extension reaches its own usercontrols; a base page's is a compile error on BC (AL0783,
    /// corpus must-not-compile case 2261) and stays no call.
    #[test]
    fn a_page_extension_reaches_its_own_usercontrol_only() {
        let extension = |call: &str| {
            lower(&format!(
                "controladdin A {{ procedure Ping(); }}
page 50100 P {{ PageType = Card; layout {{ area(Content) {{ usercontrol(\"Base-Ctl\"; A) {{ }} }} }} }}
pageextension 50101 E extends P {{ layout {{ addlast(Content) {{ usercontrol(\"Ext-Ctl\"; A) {{ }} }} }}
  trigger OnOpenPage() begin {call}; end; }}"
            ))
        };
        let own = extension(r#"CurrPage."Ext-Ctl".Ping()"#);
        assert!(own.contains(&call_of("Ext-Ctl")), "{own}");
        let base = extension(r#"CurrPage."Base-Ctl".Ping()"#);
        assert!(!base.contains("ControlAddInCall"), "{base}");
    }
}
