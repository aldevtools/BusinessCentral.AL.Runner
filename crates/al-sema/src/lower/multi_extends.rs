//! The lowering gates of an interface that extends a list of interfaces, `interface "IBoth" extends "IFirst", "ISecond"`
//! (al-runner issue 9865; the probe is corpus pull request 1786).
//!
//! A family runs as the corpus pins it (IxMultiExtends*.al, no flagged pass). The shapes the probe headers of corpus pull
//! request 1786 list as not measured are refused here, each by the facts its cell measures: IxMultiExtends.al (a Variant,
//! a Dictionary, a List beyond the measured methods) and IxMultiExtendsDefaults.al (an omitted default member called through
//! the derived interface when a base has a default member). Entry points: `gate_multi_extends`, `omitted_default_left_off`,
//! `this_call_reaches`, `multi_extends_builtin`, `multi_extends_foreach`, `multi_extends_into_variant`.
//!
//! A family that spans two apps is served when each `extends` clause of it is one the cells of IxMultiExtendsCrossApp.al
//! (and IxMultiExtends.al `BaseFromAnotherApp`) measure (`family_measured`: `extends_clause_pinned`, `defaults_pinned`,
//! `implementers_pinned`), and, marked, when the clauses are ones of the open probe (`extends_clause_probed`, assumption
//! `interface-list-of-other-app`). A call or an assignment that passes several of these clauses is a chain of measured steps, so
//! depth is not judged. The shapes that header lists as not measured are refused, and so is every other clause.
//! "Another app" is another app id, whatever the kinds of the two apps (two apps passed as APP are two apps).
use super::*;

/// How a family with a list of bases is known: by the pinned corpus, by the open probe of assumption
/// `interface-list-of-other-app`, or not at all.
enum Measured {
    Pinned,
    Probed,
    No,
}

impl<'a> Lowerer<'a> {
    /// Refuses the family of interface `iface` when it is one with a list of bases that is not measured (`family_measured`),
    /// and marks the statement when only the open probe measures it.
    pub(crate) fn gate_multi_extends(&self, iface: usize) -> L<()> {
        if !self.ws.interface_multi_extends(iface) {
            return Ok(());
        }
        match self.family_measured(iface) {
            Measured::Pinned => {}
            Measured::Probed => self.assume(al_builtins::assumptions::Assumption::InterfaceListOfOtherApp),
            Measured::No => {
                return Err(format!(
                    "interface \"{}\" is in a family with a list of bases that spans another app beyond the measured shapes: not measured (IxMultiExtendsCrossApp.al)",
                    self.ws.objects[iface].name
                ));
            }
        }
        Ok(())
    }

    /// What is known of the connected family (`connected_family`) of interface `iface`. The home app is the app of the object
    /// being lowered, which must be a workspace app. Default members are measured beside pinned clauses only.
    fn family_measured(&self, iface: usize) -> Measured {
        let reach = self.connected_family(iface);
        let pinned = reach.iter().all(|&k| self.extends_clause_pinned(k, &reach));
        let has_defaults = || reach.iter().any(|&k| self.ws.interface_has_default_member(k));
        if !self.ws.is_workspace(self.oi) || !self.defaults_pinned(&reach) || !self.implementers_pinned(&reach, pinned)
        {
            return Measured::No;
        }
        // A member the compiler's verdict is not known for: refused, but not where main ran the family, that is where the
        // other app has roots only and nothing has a default member.
        let undecided = || {
            (has_defaults() || reach.iter().any(|&k| self.foreign_derived(k)) || !pinned)
                && crate::alcodes::interface_extends::repeats_undecided_member(self.ws, &reach)
        };
        if undecided() {
            Measured::No
        } else if pinned {
            Measured::Pinned
        } else if !has_defaults() && reach.iter().all(|&k| self.extends_clause_probed(k)) {
            Measured::Probed
        } else {
            Measured::No
        }
    }

    /// Whether object `k` is of the app of the object being lowered.
    fn of_home(&self, k: usize) -> bool {
        self.ws.objects[k].app == self.ws.objects[self.oi].app
    }

    /// Whether interface `k` is of another app and extends something: a list or a chain declared there.
    fn foreign_derived(&self, k: usize) -> bool {
        !self.of_home(k) && !self.ws.interface_direct_bases(k).is_empty()
    }

    /// Whether the open probe measures the `extends` clause of interface `k`: any number of bases, each a root, a list or a
    /// one-base interface. The clause of an interface of the other app names interfaces of that app.
    fn extends_clause_probed(&self, k: usize) -> bool {
        let bases = self.ws.interface_direct_bases(k);
        self.of_home(k) || bases.iter().all(|&b| self.ws.objects[b].app == self.ws.objects[k].app)
    }

    /// Whether the `extends` clause of interface `k` of the family `reach` is one the pinned corpus has.
    fn extends_clause_pinned(&self, k: usize, reach: &[usize]) -> bool {
        let bases = self.ws.interface_direct_bases(k);
        let own_app = |b: usize| self.ws.objects[b].app == self.ws.objects[k].app;
        if self.of_home(k) {
            // A list or chain of the other app is a direct base alone (`LocalExtendsListOfOtherApp`). Roots of the other app
            // and interfaces of the home app stand in any list (`TwoRootsOfOtherApp`, `OneRootUnderTwoLists`,
            // `LocalInterfaceBelowList`, `LocalBaseIsList`).
            return bases.len() == 1 || !bases.iter().any(|&b| self.foreign_derived(b));
        }
        match bases {
            // A root of the other app is a direct base of a list (every cell with a root; beside that list,
            // `OneRootOfOtherApp_OneBase`).
            [] => reach.iter().any(|&l| {
                let list = self.ws.interface_direct_bases(l);
                list.len() >= 2 && list.contains(&k)
            }),
            // "LT IXF ChainAB" extends "LT IXF ListAB" (`ChainOfOtherApp_LocalCodeunit`).
            [base] => own_app(*base) && self.foreign_derived(*base),
            // "LT IXF ListAB" extends "LT IXF RootA", "LT IXF RootB" (`ListOfOtherApp_LocalCodeunit`).
            [first, second] => [*first, *second]
                .into_iter()
                .all(|b| own_app(b) && self.ws.interface_direct_bases(b).is_empty()),
            _ => false,
        }
    }

    /// Whether the default members of the family `reach` are where the cells have them. In a family of one app the calls
    /// decide (`omitted_default_left_off`). In one that spans two apps: a root of the other app has them, under lists of
    /// the home app (`DefaultInRootOfOtherApp_Overridden`, `DefaultInRootOfOtherApp_Omitted_ViaBase`), or a list of the
    /// home app whose bases have none (`OwnDefault_RootOfOtherApp`).
    fn defaults_pinned(&self, reach: &[usize]) -> bool {
        let has_default = |k: usize| self.ws.interface_has_default_member(k);
        if reach.iter().all(|&k| self.of_home(k)) || !reach.iter().any(|&k| has_default(k)) {
            return true;
        }
        self.one_foreign_app(reach)
            && reach.iter().all(|&k| {
                let bases = self.ws.interface_direct_bases(k);
                if !self.of_home(k) {
                    return bases.is_empty();
                }
                let own_measured =
                    !has_default(k) || (bases.len() >= 2 && !self.ws.interface_bases(k).into_iter().any(has_default));
                // With one base, BC fails on an omitted default called through `k` (header of
                // IxMultiExtendsDefaults.al), and `omitted_default_left_off` judges only families with a list.
                own_measured && !matches!(bases, [b] if !self.of_home(*b) && has_default(*b))
            })
    }

    /// Whether the objects that implement the interfaces of the family `reach` are of the measured app and kind. The lists
    /// of the home app are implemented there. With a list of the other app, a codeunit of the home app, or a codeunit or an
    /// enum of the other app implements (`ListOfOtherApp_CodeunitOfOtherApp`, `ListOfOtherApp_EnumOfOtherApp`); beside
    /// default members only a codeunit of the home app does. `pinned`: every `extends` clause of the family is pinned; the
    /// open probe has the same implementers as a list of the other app.
    fn implementers_pinned(&self, reach: &[usize], pinned: bool) -> bool {
        let implementers = |k: usize| self.ws.implementers_of(&self.ws.objects[k].name).iter().copied();
        let spans = reach.iter().any(|&k| !self.of_home(k));
        let defaults = spans && reach.iter().any(|&k| self.ws.interface_has_default_member(k));
        let foreign_list = reach.iter().any(|&k| self.foreign_derived(k));
        if pinned && !defaults && !foreign_list {
            return reach
                .iter()
                .filter(|&&k| self.ws.interface_direct_bases(k).len() >= 2)
                .all(|&k| implementers(k).all(|c| self.of_home(c)));
        }
        self.one_foreign_app(reach)
            && reach.iter().all(|&k| {
                implementers(k).all(|c| {
                    if self.of_home(c) {
                        self.ws.objects[c].kind == ObjKind::Codeunit
                    } else {
                        !defaults
                            && self.ws.objects[c].app == self.ws.objects[k].app
                            && (self.ws.objects[c].kind == ObjKind::Codeunit || self.foreign_enum_pinned(c))
                    }
                })
            })
    }

    /// Whether enum `e` of the other app has the shape of "LT IXF Kind" (`ListOfOtherApp_EnumOfOtherApp`): it lists one
    /// interface, and no enumextension, which may add values with codeunits of any app, extends it.
    fn foreign_enum_pinned(&self, e: usize) -> bool {
        self.ws.objects[e].implements.len() == 1 && self.ws.extensions_of(e).is_empty()
    }

    /// Whether the interfaces of `reach` that are not of the home app are all of one app.
    fn one_foreign_app(&self, reach: &[usize]) -> bool {
        let mut apps = reach
            .iter()
            .filter(|&&k| !self.of_home(k))
            .map(|&k| self.ws.objects[k].app);
        let first = apps.next();
        apps.all(|a| Some(a) == first)
    }

    /// Whether the connected family of interface `iface` has an interface of another app than the one being lowered.
    fn family_spans(&self, iface: usize) -> bool {
        self.connected_family(iface).iter().any(|&k| !self.of_home(k))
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
    /// `OwnDefault_BasesHaveOnlyRequiredMembers_Omitted`). A base of another app is not measured, so it is not reached.
    pub(crate) fn this_call_reaches(&self, iface: usize) -> bool {
        self.oi == iface
            || (self.ws.objects[self.oi].kind == ObjKind::Interface
                && self.ws.interface_multi_extends(self.oi)
                && self.ws.interface_bases(self.oi).contains(&iface)
                && self.of_home(iface))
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
