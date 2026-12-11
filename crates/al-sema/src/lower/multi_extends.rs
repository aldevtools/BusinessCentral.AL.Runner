//! The lowering gates of an interface that extends a list of interfaces, `interface "IBoth" extends "IFirst", "ISecond"`
//! (al-runner issue 9865; the probe is corpus pull request 1786).
//!
//! A family runs as the corpus pins it (IxMultiExtends*.al, no flagged pass). The shapes the probe headers of corpus pull
//! request 1786 list as not measured are refused here, each by the facts its cell measures: IxMultiExtends.al (a Variant,
//! a Dictionary, a List beyond the measured methods) and IxMultiExtendsDefaults.al (an omitted default member called through
//! the derived interface when a base has a default member). Entry points: `gate_multi_extends`, `omitted_default_left_off`,
//! `this_call_reaches`, `multi_extends_builtin`, `multi_extends_foreach`, `multi_extends_into_variant`.
//!
//! A family is served when it is of one app, or when every interface of another app in it is a root: a base that extends
//! nothing, and none has a default member (`family_pinned`; corpus
//! IxMultiExtends.al:510-545 `BaseFromAnotherApp`, IxMultiExtendsCrossApp.al `TwoRootsOfOtherApp`, `OneRootUnderTwoLists`,
//! `LocalInterfaceBelowList`, `LocalBaseIsList`). Every other family that spans apps keeps being refused: a
//! list or chain of the other app (cells `ChainOfOtherApp_LocalCodeunit`, `ListOfOtherApp_*`, `LocalExtendsListOfOtherApp` are
//! measured but not served yet), a default member of the other app and a codeunit of the other app that implements a list of
//! this app (not measured: header of IxMultiExtendsCrossApp.al). "Another app" is another app id, whatever the kinds of
//! the two apps (two apps passed as APP are two apps).
use super::*;

impl<'a> Lowerer<'a> {
    /// Refuses the family of interface `iface` when it is one with a list of bases that `family_pinned` does not hold for.
    pub(crate) fn gate_multi_extends(&self, iface: usize) -> L<()> {
        if self.ws.interface_multi_extends(iface) && !self.family_pinned(iface) {
            return Err(format!(
                "interface \"{}\" is in a family with a list of bases that spans another app beyond a root interface of it: not measured (IxMultiExtendsCrossApp.al)",
                self.ws.objects[iface].name
            ));
        }
        Ok(())
    }

    /// Whether the connected family (`connected_family`) of interface `iface` is the shape the corpus measures. The home app is
    /// the app of the object being lowered, which must be a workspace app. Every interface of the family is of the home app,
    /// or is a root of another app (it extends nothing, so no interface of another app extends another) and a direct base of a list of the family (the cells list the root so), and every codeunit or enum that implements an interface of the family with
    /// two or more direct bases is of the home app (IxMultiExtends.al declares the lists and their codeunits in one app).
    /// When an interface of another app is in the family, no interface of the family has a default member: the cells of
    /// IxMultiExtendsCrossApp.al that mix them are not measured on every BC version.
    fn family_pinned(&self, iface: usize) -> bool {
        let home = self.ws.objects[self.oi].app;
        let of_home = |k: usize| self.ws.objects[k].app == home;
        let reach = self.connected_family(iface);
        let spans = self.family_spans(iface);
        self.ws.is_workspace(self.oi)
            && reach.iter().all(|&k| {
                of_home(k)
                    || (self.ws.interface_direct_bases(k).is_empty()
                        && reach.iter().any(|&l| {
                            let bases = self.ws.interface_direct_bases(l);
                            bases.len() >= 2 && bases.contains(&k)
                        }))
            })
            && (!spans || reach.iter().all(|&k| !self.ws.interface_has_default_member(k)))
            && reach
                .iter()
                .filter(|&&k| self.ws.interface_direct_bases(k).len() >= 2)
                .all(|&k| {
                    self.ws
                        .implementers_of(&self.ws.objects[k].name)
                        .iter()
                        .all(|&c| of_home(c))
                })
    }

    /// Whether the connected family of interface `iface` has an interface of another app than the one being lowered.
    fn family_spans(&self, iface: usize) -> bool {
        let home = self.ws.objects[self.oi].app;
        self.connected_family(iface)
            .iter()
            .any(|&k| self.ws.objects[k].app != home)
    }

    /// Gates it for the interface the expression `node` is typed as, when it is an interface variable.
    pub(crate) fn gate_multi_extends_of(&self, node: &SyntaxNode) -> L<()> {
        match self.list_family_interface(self.ty_ref(node)) {
            Some(i) => self.gate_multi_extends(i),
            None => Ok(()),
        }
    }

    /// The connected family of interface `i`: every interface reachable from `i` over `extends`, in both directions, so a
    /// sibling base (another base of an interface that extends `i`) and its bases count too. The family the headers of
    /// IxMultiExtends.al and IxMultiExtendsDefaults.al judge for default members and apps.
    pub(crate) fn connected_family(&self, i: usize) -> Vec<usize> {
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
    /// instance the body runs on: a member of the same interface (corpus:interface:"LT CW I68"/Chain), or of a base of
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
    /// (IxMultiExtends.al and IxMultiExtendsShapes.al `Derived_AsParameterReturnValueAndListItem`), through `gate_multi_extends`.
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
                // A List of an interface of a family that spans apps is not measured (header of IxMultiExtendsCrossApp.al).
                !self.family_spans(i)
                    && self
                        .connected_family(i)
                        .iter()
                        .all(|&k| !self.ws.interface_has_default_member(k))
            });
        if measured {
            // The family gate of `gate_multi_extends` (a family that spans another app) also when only a
            // codeunit goes into the List.
            return reached.iter().try_for_each(|&i| self.gate_multi_extends(i));
        }
        Err(format!(
            "builtin {id} with an interface of a family with a list of bases: not measured (corpus pull request 1786, header of IxMultiExtends.al)"
        ))
    }

    /// `foreach` over a List of an interface of a family with a list of bases: not measured (`multi_extends_builtin`).
    pub(crate) fn multi_extends_foreach(&self, collection: &SyntaxNode) -> L<()> {
        match self.ty_of(collection) {
            Ty::List(e) if self.list_family_interface(&e).is_some() => Err(
                "foreach over a List of an interface of a family with a list of bases: not measured (corpus pull request 1786, header of IxMultiExtends.al)"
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
                "an interface of a family with a list of bases into a Variant: not measured (corpus pull request 1786, header of IxMultiExtends.al)"
                    .into(),
            );
        }
        Ok(())
    }
}
