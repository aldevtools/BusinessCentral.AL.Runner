//! The gates of assumption `enum-lists-base-and-derived-interface` (al-runner issues 10156, 10162): an enum whose `implements`
//! list names an interface and also an interface that extends it, with no value and only `DefaultImplementation`s of
//! interfaces that extend the first, cast to the first. System Application's `Email Connector` in `Email Account
//! Impl.`.GetAllAccounts is this shape. Every other enum keeps main's gate (`enum_implements_derived_only`).
//!
//! Corpus pull request 1886 (tests/al-language/codeunits/interfaces/IxEnumBaseAndDerived.al) measures it in one app, on an
//! enum with no values (`LT IXB Empty`, :172): the cast raises "Enum does not contain value N." (ArgumentOutOfRange) for an
//! asserterror (:682), after FromInteger (:719), under a guarded Codeunit.Run (:829) and in a TryFunction (:875). The cast
//! then runs as for an enum with one interface (al-vm `enum_implementation`), marked with the assumption until a bump pins
//! the pull request. Not measured, so refused: the enum, an interface of the family or the casting object in another app, a
//! family with default members, and the enum going into a List or Dictionary of an interface. Entry points:
//! `enum_implements_derived_only`, `enum_lists_both`, `enum_lists_both_gate`, `enum_lists_both_builtin`.
use super::*;

impl<'a> Lowerer<'a> {
    /// Whether the `implements` list of enum `e` names interface `target` (resolved in the enum's own file).
    fn enum_lists(&self, e: usize, target: usize) -> bool {
        let file = self.ws.objects[e].file;
        self.ws.objects[e]
            .implements
            .iter()
            .any(|p| matches!(self.ws.resolve_ref(file, ObjKind::Interface, p), Resolution::Found(i) if i == target))
    }

    /// Whether the `implements` list of enum `e` names an interface that extends `iface`, directly or through others.
    fn enum_lists_derived(&self, e: usize, iface: usize) -> bool {
        self.ws
            .interface_family(iface)
            .into_iter()
            .filter(|&d| d != iface)
            .any(|d| self.enum_lists(e, d))
    }

    /// Whether implementation entry `im` (`Implementation`, `DefaultImplementation` or `UnknownValueImplementation`) names
    /// interface `target` (resolved in the file of the enum or enumextension that declares it).
    pub(crate) fn entry_names(&self, im: &crate::members::EnumImpl, target: usize) -> bool {
        let file = self.ws.objects[im.declared_in].file;
        matches!(self.ws.resolve_ref(file, ObjKind::Interface, &im.interface), Resolution::Found(i) if i == target)
    }

    /// Whether entry `im` names an interface that extends `iface`, directly or through others.
    fn entry_names_derived(&self, im: &crate::members::EnumImpl, iface: usize) -> bool {
        self.ws
            .interface_family(iface)
            .into_iter()
            .filter(|&d| d != iface)
            .any(|d| self.entry_names(im, d))
    }

    /// Main's gate (header of IxMultiExtends.al, assumption `interface-multi-extends`): an implementation entry of enum `e`
    /// names an interface that extends `iface`, and no entry names `iface`.
    pub(crate) fn enum_implements_derived_only(&self, e: usize, iface: usize) -> bool {
        let impls = &self.members[e].enum_impls;
        impls.iter().any(|im| self.entry_names_derived(im, iface))
            && impls.iter().all(|im| !self.entry_names(im, iface))
    }

    /// The shape corpus pull request 1886 measures (enum `LT IXB Empty`, IxEnumBaseAndDerived.al:172): the list of enum
    /// `e` names `iface` and an interface that extends it, the enum has no value, and its implementation entries are one or
    /// more `DefaultImplementation`s, each of an interface that extends `iface`.
    pub(crate) fn enum_lists_both(&self, e: usize, iface: usize) -> bool {
        let impls = &self.members[e].enum_impls;
        self.enum_lists(e, iface)
            && self.enum_lists_derived(e, iface)
            && self.members[e].enum_values.is_empty()
            && !impls.is_empty()
            && impls
                .iter()
                .all(|im| im.slot == crate::members::ImplSlot::Default && self.entry_names_derived(im, iface))
    }

    /// The cast of enum `e` to `iface` in the shape of the assumption: served (marked on the outermost statement of the
    /// routine, so a foreach over its empty Ordinals() is flagged too) when the enum, every interface of the connected
    /// family and the object being lowered are of one app and no interface of the family has a default member, as the
    /// probe measures; refused otherwise.
    pub(crate) fn enum_lists_both_gate(&self, e: usize, iface: usize) -> L<()> {
        let home = self.ws.objects[self.oi].app;
        let family = self.connected_family(iface);
        let one_app = self.ws.objects[e].app == home && family.iter().all(|&k| self.ws.objects[k].app == home);
        let no_defaults = family.iter().all(|&k| !self.ws.interface_has_default_member(k));
        if one_app && no_defaults {
            self.assume_outermost(al_builtins::assumptions::Assumption::EnumListsBaseAndDerivedInterface);
            return Ok(());
        }
        Err(format!(
            "enum \"{}\" lists interface \"{}\" and an interface that extends it, with no implementation of it, {}: not measured (assumption enum-lists-base-and-derived-interface)",
            self.ws.objects[e].name,
            self.ws.objects[iface].name,
            if one_app {
                "in a family with default members"
            } else {
                "across apps"
            }
        ))
    }

    /// Builtin `id` on a List or Dictionary receiver that holds an interface, with an argument that is an enum in the shape
    /// of the assumption for that interface: not measured (corpus pull request 1886 casts by assignment, parameter and
    /// return value only), so refused.
    pub(crate) fn enum_lists_both_builtin(
        &self,
        id: &str,
        receiver: Option<&SyntaxNode>,
        args: &[SyntaxNode],
    ) -> L<()> {
        let held: Vec<usize> = match receiver.map(|r| self.ty_of(r)) {
            Some(Ty::List(e)) => vec![*e],
            Some(Ty::Dictionary(k, v)) => vec![*k, *v],
            _ => return Ok(()),
        }
        .iter()
        .filter_map(|t| match t {
            Ty::Object(ObjKind::Interface, n) => self.resolve_obj(ObjKind::Interface, n).ok(),
            _ => None,
        })
        .collect();
        for a in args {
            let Ty::Enum(n) = self.ty_ref(a) else { continue };
            let Ok(e) = self.resolve_obj(ObjKind::Enum, n) else {
                continue;
            };
            if held.iter().any(|&i| self.enum_lists_both(e, i)) {
                return Err(format!(
                    "builtin {id} with enum \"{n}\" into a collection of an interface it lists with an interface that extends it: not measured (assumption enum-lists-base-and-derived-interface)"
                ));
            }
        }
        Ok(())
    }
}
