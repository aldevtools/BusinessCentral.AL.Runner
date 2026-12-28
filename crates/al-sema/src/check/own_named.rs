//! The candidates of a call that names a page method beside a page's own procedure of the same name. The rule is
//! `own_named_page_methods`'s; this module applies it to the two call forms.
//!
//! Entry points: `own_named_member` (`X.Name`), `own_named_bare` (`Name(..)`).
use super::*;
use crate::own_named_page_methods::{
    BesideOwn, CaptionReceiver, call_args, caption_names_platform, own_captions, platform_beside_own,
};

impl<'a> Checker<'a> {
    /// `X.Name` on a page variable or `CurrPage`: the platform method where BC names it beside an own procedure. `node`
    /// is the member, `recv` its receiver.
    pub(super) fn own_named_member(
        &mut self,
        sc: &Scope,
        node: &SyntaxNode,
        recv: &SyntaxNode,
        base_ty: &Ty,
        mname: &str,
    ) -> Option<E> {
        let Ty::Object(ObjKind::Page, page) = base_ty else {
            return None;
        };
        if recv.kind() != SyntaxKind::NameRef {
            return None;
        }
        let page = self.resolve(sc, ObjKind::Page, page)?;
        let receiver = if infer::is_currpage(sc, recv) {
            CaptionReceiver::CurrPage
        } else {
            CaptionReceiver::PageVariable
        };
        let args = call_args(node);
        if mname.eq_ignore_ascii_case("Caption") {
            let own = own_captions(self.ws, page);
            if own.is_empty() || !caption_names_platform(self.ws, receiver, args, &own, sc.oi) {
                return None;
            }
            return Some(E::Callable(self.catalog_cands("Page", "Caption", true, base_ty)));
        }
        // An assignment (`CurrPage.Update := v`) is not one of the measured forms.
        let assigned = node
            .parent()
            .is_some_and(|p| p.kind() == SyntaxKind::AssignStmt && p.first_child().as_ref() == Some(node));
        if receiver != CaptionReceiver::CurrPage || assigned {
            return None;
        }
        let found = platform_beside_own(self.ws, sc.oi, mname, args, true)?;
        Some(E::Callable(self.beside_own_cands(sc, mname, base_ty, found)))
    }

    /// The bare call `Name(..)` in a page or page extension: the platform method where BC names it beside an own
    /// procedure. `call` is the call node.
    pub(super) fn own_named_bare(&self, sc: &Scope, call: &SyntaxNode, n: &str) -> Option<Vec<Cand>> {
        let page = match self.ws.objects[sc.oi].kind {
            ObjKind::Page => sc.oi,
            ObjKind::PageExtension => self.ws.extension_target(sc.oi)?,
            _ => return None,
        };
        let me @ Ty::Object(ObjKind::Page, _) = sc.globals.get("currpage")? else {
            return None;
        };
        if n.eq_ignore_ascii_case("Caption") {
            let own = own_captions(self.ws, page);
            if own.is_empty() || !caption_names_platform(self.ws, CaptionReceiver::Bare, call_args(call), &own, sc.oi) {
                return None;
            }
            return Some(self.catalog_cands("Page", "Caption", true, me));
        }
        let found = platform_beside_own(self.ws, sc.oi, n, call_args(call), false)?;
        Some(self.beside_own_cands(sc, n, me, found))
    }

    /// The platform forms of `name`, joined by the own procedure where the argument type picks between the two.
    fn beside_own_cands(&self, sc: &Scope, name: &str, me: &Ty, found: BesideOwn) -> Vec<Cand> {
        let mut c = self.catalog_cands("Page", name, true, me);
        if found == BesideOwn::Overload {
            c.extend(
                self.members[sc.oi]
                    .procedures_named(name)
                    .iter()
                    .map(|p| fit::proc_cand(p)),
            );
        }
        c
    }
}
