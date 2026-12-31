//! Calls on a `usercontrol` of a page (`CurrPage.<name>.<procedure>()`): which names are one, and what such a call
//! lowers to. The error it raises is al-vm `control_add_in.rs`.

use super::Lowerer;
use crate::workspace::ObjKind;
use al_ir as ir;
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

    /// The call `node` of a procedure of the add-in of usercontrol `control` (ADR-027 section 3 row 18): it raises
    /// the add-in's not-instantiated error when it runs (al-vm `control_add_in.rs`, pinned by corpus:"LT AC ControlAddIn").
    /// The error names the page; only pages without a caption are pinned (the TZ fixtures, LT AO Addin Card, LT F3 Addin
    /// Page), so the call on a page with a caption refuses when it runs. The arguments are not evaluated; whether BC
    /// evaluates one that calls a procedure before the error is not pinned, so such a call refuses when it runs too.
    pub(crate) fn control_add_in_call(&self, node: &SyntaxNode, control: String, args: &[SyntaxNode]) -> ir::Expr {
        let refused = |why: &str| ir::Expr::Refused(format!("call `{}`: {why}", node.text()));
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
        if args.iter().any(|a| ast::contains_kind(a, SyntaxKind::CallExpr)) {
            return refused(
                "a control add-in call with an argument that calls a procedure (whether BC evaluates it before the error is not pinned)",
            );
        }
        ir::Expr::ControlAddInCall {
            control,
            page: self.ws.objects[page].name.clone(),
        }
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
