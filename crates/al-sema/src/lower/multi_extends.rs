//! The lowering gates of assumption `interface-multi-extends` (al-runner issue 9865): an interface that extends a list of
//! interfaces, `interface "IBoth" extends "IFirst", "ISecond"`.
//!
//! A shape of such a family runs as a flagged pass (`mark_multi_extends`). The shapes the probe headers of corpus pull
//! request 1786 list as not measured are refused here, each by the facts its cell measures: IxMultiExtends.al (a Variant,
//! a Dictionary, a List beyond the measured methods, a base of another app with default members; of another app, only cell
//! `BaseFromAnotherApp` is measured) and IxMultiExtendsDefaults.al
//! (an omitted default member called through the derived interface when a base has a default member). Entry points:
//! `mark_multi_extends`, `omitted_default_left_off`, `this_call_reaches`, `multi_extends_builtin`, `multi_extends_foreach`,
//! `multi_extends_into_variant`.
//!
//! "Another app" is another app id: the app of an object compared with the home app, the app of the code being lowered,
//! whatever the kinds of the two apps (two apps passed as APP are two apps). A family whose interfaces or list implementers
//! span more than one app runs only in the shape of cell `BaseFromAnotherApp` of IxMultiExtends.al
//! (`family_of_one_app_or_cell`).
use super::*;

impl<'a> Lowerer<'a> {
    /// Marks the flagged pass of assumption `interface-multi-extends` when interface `iface` is one of its shapes, and refuses
    /// the family when `family_of_one_app_or_cell` does not hold.
    pub(crate) fn mark_multi_extends(&self, iface: usize) -> L<()> {
        if !self.ws.interface_multi_extends(iface) {
            return Ok(());
        }
        if !self.family_of_one_app_or_cell(iface) {
            return Err(format!(
                "interface \"{}\" is in a family with a list of bases and an interface of another app in a shape other than a base without bases or default members of local interfaces with a list: not measured (assumption interface-multi-extends)",
                self.ws.objects[iface].name
            ));
        }
        self.assume(al_builtins::assumptions::Assumption::InterfaceMultiExtends);
        Ok(())
    }

    /// Whether the connected family (`connected_family`) of interface `iface` is served for the code being lowered. Its home
    /// app is the app of the object being lowered, which must be a workspace app. Every codeunit or enum that implements an
    /// interface of the family with two or more direct bases is of the home app (the cell's codeunit is, IxMultiExtends.al:86 and :194). Then: every
    /// interface of the family is of the home app, or every interface of another app has the facts of cell
    /// `BaseFromAnotherApp` of IxMultiExtends.al (`measured_base_of_another_app`) and no interface of the family has a
    /// default member (the header lists "an interface that extends an interface of another app and has default members" as
    /// not measured). Every other family that spans more than one app is refused.
    fn family_of_one_app_or_cell(&self, iface: usize) -> bool {
        let home = self.ws.objects[self.oi].app;
        let of_home = |k: usize| self.ws.objects[k].app == home;
        let reach = self.connected_family(iface);
        let implementers_of_home = reach
            .iter()
            .filter(|&&k| self.ws.interface_direct_bases(k).len() >= 2)
            .all(|&k| {
                self.ws
                    .implementers_of(&self.ws.objects[k].name)
                    .iter()
                    .all(|&c| of_home(c))
            });
        self.ws.is_workspace(self.oi)
            && implementers_of_home
            && (reach.iter().all(|&k| of_home(k))
                || (reach
                    .iter()
                    .all(|&k| of_home(k) || self.measured_base_of_another_app(k, home))
                    && reach.iter().all(|&k| !self.ws.interface_has_default_member(k))))
    }

    /// Whether interface `k` of an app other than `home` has the facts of cell `BaseFromAnotherApp` of IxMultiExtends.al
    /// (`IALTCrossCompute` of the internals fixture app, a direct base of the test app's `LT IX IXApp extends
    /// IALTCrossCompute, "LT IX ISecond"`): it has no bases and no default member, and every interface that extends it is of
    /// app `home` and lists two or more bases.
    fn measured_base_of_another_app(&self, k: usize, home: usize) -> bool {
        self.ws.interface_direct_bases(k).is_empty()
            && !self.ws.interface_has_default_member(k)
            && self
                .ws
                .interface_direct_extenders(k)
                .iter()
                .all(|&d| self.ws.objects[d].app == home && self.ws.interface_direct_bases(d).len() >= 2)
    }

    /// Marks it for the interface the expression `node` is typed as, when it is an interface variable.
    pub(crate) fn mark_multi_extends_of(&self, node: &SyntaxNode) -> L<()> {
        match self.list_family_interface(self.ty_ref(node)) {
            Some(i) => self.mark_multi_extends(i),
            None => Ok(()),
        }
    }

    /// The connected family of interface `i`: every interface reachable from `i` over `extends`, in both directions, so a
    /// sibling base (another base of an interface that extends `i`) and its bases count too. The family the headers of
    /// IxMultiExtends.al and IxMultiExtendsDefaults.al judge for default members and interfaces of another app.
    fn connected_family(&self, i: usize) -> Vec<usize> {
        let mut out = vec![i];
        let mut next = 0;
        while next < out.len() {
            let k = out[next];
            for n in self
                .ws
                .interface_family(k)
                .into_iter()
                .chain(self.ws.interface_bases(k))
            {
                if !out.contains(&n) {
                    out.push(n);
                }
            }
            next += 1;
        }
        out
    }

    /// The interface type `t` names, when it is one of a family with a list of bases.
    fn list_family_interface(&self, t: &Ty) -> Option<usize> {
        let Ty::Object(ObjKind::Interface, n) = t else {
            return None;
        };
        self.resolve_obj(ObjKind::Interface, n)
            .ok()
            .filter(|&i| self.ws.interface_multi_extends(i))
    }

    /// Whether a codeunit that omits a default member is left off the targets of a call through interface `through`, so a
    /// call on its instance refuses when it runs (`Session::interface_target_value`): BC raises an uncatchable CLR exception
    /// ("C# compilation has failed ... CS0103") for an omitted default member called through a derived interface when a base
    /// of it has a default member, for an inherited default, a default of the derived interface itself and of an interface that
    /// extends it (header of IxMultiExtendsDefaults.al). Only a family with a list of bases is judged; with default members in
    /// the derived interface alone the call works (cells `OwnDefault_...`).
    pub(crate) fn omitted_default_left_off(&self, through: usize) -> bool {
        self.ws.interface_multi_extends(through)
            && self
                .ws
                .interface_bases(through)
                .into_iter()
                .any(|b| self.ws.interface_has_default_member(b))
    }

    /// Whether a call without a receiver of member of `iface` in a default body of the object being lowered calls it on the
    /// instance the body runs on: a member of the same interface (codeunits/CwDefaultInterfaceMethods.al:30-33), or of a base of
    /// an interface of a family with a list of bases (IxMultiExtendsDefaults.al `OwnCall`, cell
    /// `OwnDefault_BasesHaveOnlyRequiredMembers_Omitted`).
    pub(crate) fn this_call_reaches(&self, iface: usize) -> bool {
        self.oi == iface
            || (self.ws.objects[self.oi].kind == ObjKind::Interface
                && self.ws.interface_multi_extends(self.oi)
                && self.ws.interface_bases(self.oi).contains(&iface))
    }

    /// Builtin `id` on `receiver` with `args`, where the receiver is a List or Dictionary of an interface of a family with a
    /// list of bases, or an argument is such an interface. Measured, so served: `Add`, `Get(Index, var Item)` and `Count` of a
    /// List of an interface of the family, filled from the derived interface, in a connected family without default members
    /// (IxMultiExtends.al and IxMultiExtendsShapes.al `Derived_AsParameterReturnValueAndListItem`), through `mark_multi_extends`.
    /// Everything else is refused:
    /// a Dictionary, a List of Variant, another method, and a family with default members (headers of both files).
    pub(crate) fn multi_extends_builtin(&self, id: &str, receiver: Option<&SyntaxNode>, args: &[SyntaxNode]) -> L<()> {
        let recv = receiver.map(|r| self.ty_of(r));
        let mut reached: Vec<usize> = args
            .iter()
            .filter_map(|a| self.list_family_interface(self.ty_ref(a)))
            .collect();
        let element = match &recv {
            Some(Ty::List(e)) => self.list_family_interface(e),
            _ => None,
        };
        reached.extend(element);
        if let Some(Ty::Dictionary(k, v)) = &recv {
            reached.extend(
                self.list_family_interface(k)
                    .into_iter()
                    .chain(self.list_family_interface(v)),
            );
        }
        if reached.is_empty() {
            return Ok(());
        }
        let measured = element.is_some()
            && matches!(id, "List.Add#1" | "List.Get#2" | "List.Count#1")
            && reached.iter().all(|&i| {
                self.connected_family(i)
                    .iter()
                    .all(|&k| !self.ws.interface_has_default_member(k))
            });
        if measured {
            // The family gate of `mark_multi_extends` (an interface of another app) and the flagged mark, also when only a
            // codeunit goes into the List.
            return reached.iter().try_for_each(|&i| self.mark_multi_extends(i));
        }
        Err(format!(
            "builtin {id} with an interface of a family with a list of bases: not measured (assumption interface-multi-extends)"
        ))
    }

    /// `foreach` over a List of an interface of a family with a list of bases: not measured (`multi_extends_builtin`).
    pub(crate) fn multi_extends_foreach(&self, collection: &SyntaxNode) -> L<()> {
        match self.ty_of(collection) {
            Ty::List(e) if self.list_family_interface(&e).is_some() => Err(
                "foreach over a List of an interface of a family with a list of bases: not measured (assumption interface-multi-extends)"
                    .into(),
            ),
            _ => Ok(()),
        }
    }

    /// A value of interface type going into a Variant (an assignment, an exit value, an argument): the header of
    /// IxMultiExtends.al lists a Variant that holds a derived interface as not measured. Refused for an interface of a family
    /// with a list of bases.
    pub(crate) fn multi_extends_into_variant(&self, target: &Ty, node: &SyntaxNode) -> L<()> {
        if matches!(target, Ty::Variant) && self.list_family_interface(self.ty_ref(node)).is_some() {
            return Err(
                "an interface of a family with a list of bases into a Variant: not measured (assumption interface-multi-extends)"
                    .into(),
            );
        }
        Ok(())
    }
}
