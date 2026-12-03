//! The rule of assumption `enum-lists-base-and-derived-interface` (al-runner issues 10156, 10162): the cast of an enum
//! whose `implements` list names an interface and also an interface that extends it (System Application's `Email
//! Connector`) to an interface I of that list.
//!
//! Corpus pull request 1886 measures it on BC 27, 28 and 29 (IxEnumBaseAndDerived.al, IxEnumOtherInterface.al,
//! IxEnumCrossApp.al): an ordinal with a value gets the codeunit the value names for I, else I's
//! `DefaultImplementation`; entries for other interfaces play no part. An ordinal with no value gets I's
//! `UnknownValueImplementation`; without one, "Enum does not contain value N." when the enum declares no
//! `UnknownValueImplementation` at all, else "Unable to cast enum '<name>' with value 'N' to interface at index i. Try to
//! recompile dependent extensions." (code Argument), i being I's position in the list. Where the enum, the interfaces,
//! the values and the codeunits live changes nothing.
//!
//! Main's lowering gives the same result for every such cast but two: it refuses the cast when no implementation entry
//! names I and one names an interface that extends I (`enum_implements_derived_only`, pinned "cannot publish" only for a
//! list that does not name I), and it raises "Enum does not contain value N." where the rule raises "Unable to cast".
//! Only those two are served here, marked; every other cast keeps main's lowering. Entry points: `enum_family_cast`,
//! `enum_implements_derived_only`, `enum_lists_both_builtin`.
use super::*;

/// What the rule of the assumption makes of the cast of an enum to an interface.
pub(crate) enum FamilyCast {
    /// Main's lowering: the rule does not apply or gives main's result.
    Main,
    /// Served under the assumption. `cast_index`: an ordinal with no value and no `UnknownValueImplementation` of the
    /// interface raises "Unable to cast enum ..." at this list position (IR `Expr::EnumImpl`).
    Served { cast_index: Option<u32> },
}

impl<'a> Lowerer<'a> {
    /// The position of interface `target` in the `implements` list of enum `e` (resolved in the enum's own file).
    fn enum_list_position(&self, e: usize, target: usize) -> Option<usize> {
        let file = self.ws.objects[e].file;
        self.ws.objects[e].implements.iter().position(
            |p| matches!(self.ws.resolve_ref(file, ObjKind::Interface, p), Resolution::Found(i) if i == target),
        )
    }

    /// The interfaces the `implements` list of enum `e` names.
    fn enum_listed(&self, e: usize) -> Vec<usize> {
        let file = self.ws.objects[e].file;
        self.ws.objects[e]
            .implements
            .iter()
            .filter_map(|p| match self.ws.resolve_ref(file, ObjKind::Interface, p) {
                Resolution::Found(i) => Some(i),
                _ => None,
            })
            .collect()
    }

    /// Whether the `implements` list of enum `e` names an interface and an interface that extends it, directly or through
    /// others (the enums of corpus pull request 1886).
    fn enum_lists_base_and_derived(&self, e: usize) -> bool {
        let listed = self.enum_listed(e);
        listed.iter().any(|&b| {
            self.ws
                .interface_family(b)
                .iter()
                .any(|&d| d != b && listed.contains(&d))
        })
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

    /// The `UnknownValueImplementation` entries of enum `e` (only the enum declares them).
    fn enum_unknown_entries(&self, e: usize) -> impl Iterator<Item = &crate::members::EnumImpl> {
        self.members[e]
            .enum_impls
            .iter()
            .filter(move |im| im.slot == crate::members::ImplSlot::Unknown)
    }

    /// The rule for the cast of enum `e` to `iface`. Served, and marked, only where it differs from main's lowering:
    /// main refused the cast (`enum_implements_derived_only`; the outermost statement of the routine carries the mark, as
    /// the routine lowers now: a foreach over the empty `Ordinals()` of `Email Connector` in GetAllAccounts), or a missing
    /// ordinal raises "Unable to cast" where main raised "Enum does not contain value N." (the statement carries it).
    /// Not measured: a list position past 2 for that error (IxEnumOtherInterface.al:498 measures 2), enumextensions in
    /// three or more apps (IxEnumCrossApp.al measures two), and a listed interface of a family with default members.
    /// Such a cast keeps main's result: refused where main refused it, else main's lowering.
    pub(crate) fn enum_family_cast(&self, e: usize, iface: usize) -> L<FamilyCast> {
        let Some(position) = self.enum_list_position(e, iface) else {
            return Ok(FamilyCast::Main);
        };
        if !self.enum_lists_base_and_derived(e) {
            return Ok(FamilyCast::Main);
        }
        let main_refuses = self.enum_implements_derived_only(e, iface);
        let cannot_cast = self.enum_unknown_entries(e).next().is_some()
            && self.enum_unknown_entries(e).all(|im| !self.entry_names(im, iface));
        if !main_refuses && !cannot_cast {
            return Ok(FamilyCast::Main);
        }
        let mut extension_apps: Vec<_> = self
            .ws
            .extensions_of(e)
            .iter()
            .map(|&x| self.ws.objects[x].app)
            .collect();
        extension_apps.sort();
        extension_apps.dedup();
        let defaults = self.enum_listed(e).into_iter().any(|i| {
            self.connected_family(i)
                .iter()
                .any(|&k| self.ws.interface_has_default_member(k))
        });
        let unmeasured = if cannot_cast && position > 2 {
            Some(format!("at list position {position}"))
        } else if extension_apps.len() >= 3 {
            Some("with enumextensions in three or more apps".to_string())
        } else if defaults {
            Some("with an interface of a family with default members".to_string())
        } else {
            None
        };
        match unmeasured {
            None if main_refuses => {
                self.assume_outermost(al_builtins::assumptions::Assumption::EnumListsBaseAndDerivedInterface);
                Ok(FamilyCast::Served {
                    cast_index: cannot_cast.then_some(position as u32),
                })
            }
            None => {
                self.assume(al_builtins::assumptions::Assumption::EnumListsBaseAndDerivedInterface);
                Ok(FamilyCast::Served {
                    cast_index: Some(position as u32),
                })
            }
            Some(why) if main_refuses => Err(format!(
                "enum \"{}\" lists interface \"{}\" and an interface that extends it, {why}: not measured (assumption enum-lists-base-and-derived-interface)",
                self.ws.objects[e].name, self.ws.objects[iface].name,
            )),
            Some(_) => Ok(FamilyCast::Main),
        }
    }

    /// Builtin `id` on a List or Dictionary receiver that holds an interface, with an argument that is an enum whose cast
    /// to that interface main refused and the rule serves: not measured (corpus pull request 1886 casts by assignment,
    /// parameter and return value only), so refused as on main.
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
            if held.iter().any(|&i| {
                self.enum_list_position(e, i).is_some()
                    && self.enum_lists_base_and_derived(e)
                    && self.enum_implements_derived_only(e, i)
            }) {
                return Err(format!(
                    "builtin {id} with enum \"{n}\" into a collection of an interface it lists with an interface that extends it: not measured (assumption enum-lists-base-and-derived-interface)"
                ));
            }
        }
        Ok(())
    }
}
