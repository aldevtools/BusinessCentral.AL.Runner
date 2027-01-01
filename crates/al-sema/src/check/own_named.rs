//! The candidates of a call that names a page method beside a page's own procedure of the same name. The rule is
//! `own_named_page_methods`'s; this module applies it to the two call forms.
//!
//! Entry points: `own_named_member` (`X.Name`), `own_named_bare` (`Name(..)`).
use super::*;
use crate::own_named_page_methods::{
    BesideOwn, CaptionReceiver, call_args, caption_names_platform, declares_selection, own_captions,
    page_variable_selection, platform_beside_own, reachable,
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
        if receiver != CaptionReceiver::CurrPage {
            return self.own_selection_of_variable(sc, node, page, base_ty, mname);
        }
        if assigned {
            return None;
        }
        let found = platform_beside_own(self.ws, sc.oi, mname, node, true)?;
        Some(E::Callable(self.beside_own_cands(sc, mname, base_ty, found)))
    }

    /// `P.SetSelectionFilter(R)` on a variable of page `page`, which declares one itself: the type of the argument picks
    /// between the platform method and the own procedures the calling code can reach (a `local` one it cannot).
    fn own_selection_of_variable(
        &mut self,
        sc: &Scope,
        node: &SyntaxNode,
        page: usize,
        base_ty: &Ty,
        mname: &str,
    ) -> Option<E> {
        if !page_variable_selection(mname, node) || !declares_selection(self.ws, page) {
            return None;
        }
        let Some(E::Callable(own)) = self.member(sc, base_ty, mname) else {
            return None;
        };
        let mut c = self.catalog_cands("Page", mname, true, base_ty);
        c.extend(own.into_iter().filter(|o| {
            let Res::Proc { object, offset } = o.target else {
                return false;
            };
            let local = self.members[object]
                .procedures_named(mname)
                .iter()
                .any(|p| p.offset == offset && p.local);
            reachable(sc.oi, object, local)
        }));
        Some(E::Callable(c))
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
        let found = platform_beside_own(self.ws, sc.oi, n, call, false)?;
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
