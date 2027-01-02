//! The object an `[EventSubscriber]` names as its publisher (al-runner issue 8171). BC binds a subscriber to the publisher object
//! the compiler resolved its name to. Where one visible object has the name, that object. Where several have it (the same name in
//! two namespaces of two apps; one app may not declare it twice, AL0197), the subscriber's file decides, by the shapes
//! events/subscriber-namespace/ pins (corpus:"LT SN Using Tests"/SubscriberViaUsing_PingAlpha, corpus:"LT SN Using Tests"/SubscriberViaUsing_PingBeta a `using` and the qualified names, corpus:"LT SN Own Ns Tests"/SubscriberViaOwnNamespace_PingAlpha, corpus:"LT SN Own Ns Tests"/SubscriberViaOwnNamespace_PingBeta the
//! file's own namespace, corpus:"LT SN Own Using Tests"/SubscriberOwnNamespaceAndUsing_PingAlpha, corpus:"LT SN Own Using Tests"/SubscriberOwnNamespaceAndUsing_PingBeta the own namespace over a `using`); every other shape names none of them.
//!
//! the object an `[EventSubscriber]` names as its publisher, resolved in the subscriber's file (al-
//! runner issue 8171): one visible object of the name, or among several the twin a qualified name,
//! the file's own namespace or exactly one `using` names (events/subscriber-namespace/), else none
//! (`ir::PublisherRef`, which lowering puts on `ir::Attribute::publisher` and al-vm `events.rs` binds
//! by); `scanned_subscriber_publishers` fills the index of `subscribers_of` from it. Entry points:
//! `subscriber_publisher`, `pick_twin`.

use super::{ObjKind, Workspace, eq_ns};
use al_ir::PublisherRef;
use al_syntax::ast;
use al_syntax::scan::ScannedSubscriber;

/// What an `[EventSubscriber]` subscribes with besides the publisher: the part of the subscription that a table twin's pick
/// depends on (corpus:"LT SN Using Tests", corpus:"LT SN Own Ns Tests", their TableSubscriber tests, measure a manual subscriber, an event the table declares with `[IntegrationEvent]`, and an empty element).
#[derive(Debug, Clone, Copy, Default)]
pub struct Subscription<'a> {
    /// The word before `::` in the publisher argument (`Codeunit`, `Database`, ...); empty for a bare id.
    pub word: &'a str,
    /// The event name as written (an identifier or a quoted text).
    pub event: &'a str,
    /// The element argument as written.
    pub element: &'a str,
    /// The subscriber's codeunit has `EventSubscriberInstance = Manual`.
    pub manual: bool,
}

/// What leaving out the twins the subscriber's app cannot access gives. The pick of the names over all twins stands only
/// where none is left out, so a left-out twin is never bound.
enum AccessPick {
    /// The app can access every twin.
    NoneLeftOut,
    /// Some twin is left out, and the subscriber binds this accessible one.
    Binds(usize),
    /// Some twin is left out, and which one the subscriber binds is not measured, or the file's names reach no accessible
    /// twin (alc rejects that: AL0161, AL0118).
    NoAnswer,
}

/// The kind the word of a publisher constant names, for the pairs of `ObjectType` and another kind's word that corpus PR 3005
/// measures ("EVT KWD Tests", assumption `event-subscriber-word-constant`); `None` for the kind's own word and every other pair.
fn other_kind_word(kind: ObjKind, word: &str) -> Option<ObjKind> {
    let named = match word.to_ascii_lowercase().as_str() {
        "codeunit" => ObjKind::Codeunit,
        "database" => ObjKind::Table,
        "page" => ObjKind::Page,
        "report" => ObjKind::Report,
        _ => return None,
    };
    matches!(
        (kind, named),
        (ObjKind::Codeunit, ObjKind::Report | ObjKind::Page | ObjKind::Table)
            | (ObjKind::Report, ObjKind::Codeunit | ObjKind::Page)
            | (ObjKind::Table, ObjKind::Codeunit | ObjKind::Report)
            | (ObjKind::Page, ObjKind::Codeunit)
    )
    .then_some(named)
}

/// The one pair of `ObjectType` and another kind's word for which an id no object has is measured to name nothing:
/// `ObjectType::Codeunit` with `Report::` (must-not-compile 6331-event-subscriber-report-constant-as-codeunit-id.al;
/// corpus PR 3116). The other pairs of [`other_kind_word`] keep the lookup by name there.
fn name_never_used(kind: ObjKind, word: &str) -> bool {
    kind == ObjKind::Codeunit && word.eq_ignore_ascii_case("report")
}

impl Workspace {
    /// The id a constant with the word of another kind than the `ObjectType` stands for ([`other_kind_word`]): that of the one
    /// visible object the constant names. `None`: another pair of kinds, a number after the word, or not exactly one object.
    fn constant_id(&self, file: usize, kind: ObjKind, parts: &[String], word: &str) -> Option<u32> {
        let named_kind = other_kind_word(kind, word)?;
        if parts.last()?.parse::<u32>().is_ok() {
            return None;
        }
        let &[named] = self.publisher_candidates(file, named_kind, parts).as_slice() else {
            return None;
        };
        self.objects[named].id
    }

    /// The publisher of a subscriber whose constant is only an id ([`Self::constant_id`]): the one visible object of `kind` with
    /// that id, and [`PublisherRef::NotVisible`] where there is none and [`name_never_used`]. `None`: the lookup by name
    /// answers (no such constant, the name and the id are one object, several objects of the id, or an unmeasured pair).
    fn publisher_by_constant(&self, file: usize, kind: ObjKind, parts: &[String], word: &str) -> Option<PublisherRef> {
        let id = self.constant_id(file, kind, parts, word)?.to_string();
        let publisher = match self.publisher_candidates(file, kind, &[id]).as_slice() {
            &[publisher] => publisher,
            [] if name_never_used(kind, word) => return Some(PublisherRef::NotVisible),
            _ => return None,
        };
        let by_name = self.publisher_candidates(file, kind, parts);
        // Name and id are one object: both readings agree, so the lookup by name answers.
        (by_name != [publisher]).then(|| PublisherRef::ByConstant {
            object: publisher as u32,
            by_name: by_name.iter().map(|&o| o as u32).collect(),
        })
    }

    /// The id of a constant that names no object of `kind` although BC needs one ([`name_never_used`]): alc's AL0185. `None`
    /// also where the object may be elsewhere: a dependency or the platform app is not loaded, a package's objects cannot be
    /// listed, or a package without AL source declares it.
    pub(crate) fn id_no_object_has(&self, file: usize, kind: ObjKind, parts: &[String], word: &str) -> Option<u32> {
        let id = self.constant_id(file, kind, parts, word)?;
        let absent = name_never_used(kind, word)
            && self.publisher_candidates(file, kind, &[id.to_string()]).is_empty()
            && self.no_app_absent(self.files[file].app)
            && self.unsourced.unlisted.is_empty()
            && self
                .unsourced
                .name_of(|o| o.kind == kind && i64::from(o.id) == i64::from(id))
                .is_none();
        absent.then_some(id)
    }

    /// What the publisher name `parts` (namespace segments and name, or one numeric id) of kind `kind` names from `file`, as indexes
    /// into `objects` (the indexes of the program the compile makes).
    ///
    /// A qualified name that `Codeunit::Ns.Name` resolves to the object of a package without AL source
    /// ([`Self::unsourced_object_id`]) names no loaded object: [`PublisherRef::NotVisible`], whatever loaded objects have the
    /// name in other namespaces (ADR-013, amendment 2026-12-26).
    ///
    /// Else the candidates are [`Self::publisher_candidates`]. None: [`PublisherRef::NotVisible`]. One: [`PublisherRef::Only`].
    /// Several: [`PublisherRef::Picked`] or [`PublisherRef::PickedAssumed`] when [`Self::pick_twin`] names one, else
    /// [`PublisherRef::Unpicked`].
    pub fn subscriber_publisher(
        &self,
        file: usize,
        kind: ObjKind,
        parts: &[String],
        sub: &Subscription,
    ) -> PublisherRef {
        if let Some(publisher) = self.publisher_by_constant(file, kind, parts, sub.word) {
            return publisher;
        }
        if parts.len() > 1 && self.unsourced_object_id(file, kind, parts).is_some() {
            return PublisherRef::NotVisible;
        }
        let twins = self.publisher_candidates(file, kind, parts);
        let index = |i: usize| i as u32;
        match twins.as_slice() {
            [] => PublisherRef::NotVisible,
            [one] => PublisherRef::Only(index(*one)),
            _ => {
                let all = twins.iter().copied().map(index).collect();
                let named = self.pick_twin(file, kind, parts, &twins, sub);
                let picked = match self.pick_accessible_twin(file, kind, parts, &twins, sub) {
                    AccessPick::NoneLeftOut => named,
                    // Where leaving out the inaccessible twins changes nothing, the mark is that of the names.
                    AccessPick::Binds(object) => named.filter(|&(n, _)| n == object).or(Some((object, true))),
                    AccessPick::NoAnswer => None,
                };
                match picked {
                    Some((object, false)) => PublisherRef::Picked {
                        object: index(object),
                        twins: all,
                    },
                    Some((object, true)) => PublisherRef::PickedAssumed {
                        object: index(object),
                        twins: all,
                    },
                    None => PublisherRef::Unpicked(all),
                }
            }
        }
    }

    /// The objects of kind `kind` and the name (or, for one numeric part, the id) of `parts` in the apps `file`'s app sees,
    /// without the moved stubs that give way to a real object (`without_moved_stubs`).
    fn publisher_candidates(&self, file: usize, kind: ObjKind, parts: &[String]) -> Vec<usize> {
        let Some(name) = parts.last() else {
            return Vec::new();
        };
        let named = match parts {
            [one] => match one.parse::<u32>() {
                Ok(id) => self.by_id.get(&(kind, id)),
                Err(_) => self.by_name.get(&(kind, name.to_lowercase())),
            },
            _ => self.by_name.get(&(kind, name.to_lowercase())),
        };
        let app = self.files[file].app;
        let visible: Vec<usize> = named
            .into_iter()
            .flatten()
            .copied()
            .filter(|&i| self.sees(app, self.objects[i].app))
            .collect();
        self.without_moved_stubs(None, false, visible)
    }

    /// The one of `twins` picked when the twins `file`'s app cannot access are no candidates: alc leaves out an
    /// `Access = Internal` object of an app without the grant (twin access cells, corpus PR 2560, not pinned yet;
    /// a local run on BC 28, minor 5, binds the accessible twin).
    fn pick_accessible_twin(
        &self,
        file: usize,
        kind: ObjKind,
        parts: &[String],
        twins: &[usize],
        sub: &Subscription,
    ) -> AccessPick {
        let app = self.files[file].app;
        let accessible: Vec<usize> = twins.iter().copied().filter(|&i| self.accessible(app, i)).collect();
        let f = &self.files[file];
        let reaches = |ns: &Option<String>| match parts {
            [.., _, _] => eq_ns(ns, &Some(parts[..parts.len() - 1].join("."))),
            _ => {
                f.namespace.is_none()
                    || ns.is_none()
                    || eq_ns(ns, &f.namespace)
                    || f.usings.iter().any(|u| eq_ns(ns, &Some(u.clone())))
            }
        };
        if accessible.len() == twins.len() {
            return AccessPick::NoneLeftOut;
        }
        // One accessible twin is picked whatever the names say, so they must reach it.
        if !accessible.iter().any(|&i| reaches(&self.objects[i].namespace)) {
            return AccessPick::NoAnswer;
        }
        match self.pick_twin(file, kind, parts, &accessible, sub) {
            Some((object, _)) => AccessPick::Binds(object),
            None => AccessPick::NoAnswer,
        }
    }

    /// Whether code of app `app` can name `object`: its own app's, not `Access = Internal`, or of an app that grants
    /// `app` its internals.
    fn accessible(&self, app: usize, object: usize) -> bool {
        let owner = self.objects[object].app;
        owner == app
            || !self.access(object).is_some_and(|a| a.eq_ignore_ascii_case("Internal"))
            || self.internals_grant_between(&self.apps[owner].id, app)
    }

    /// The `Access` property of `object`.
    fn access(&self, object: usize) -> Option<String> {
        let access = self
            .object_ast(object)
            .properties()
            .find(|p| p.name().eq_ignore_ascii_case("Access"));
        access.map(|p| p.value_text().to_string())
    }

    /// The one of `twins` that the publisher name `parts`, written in `file`, names; `None` outside the measured shapes. The
    /// shapes are measured on codeunit twins that each have a namespace (events/subscriber-namespace/: two
    /// codeunits "Shared Name" in namespaces of two apps), so `kind` is `Codeunit` or a measured table shape, and every twin
    /// given here has a namespace.
    /// Table twins are picked by the same shapes, for the subscription the table cells measure: a manual subscriber, an empty
    /// element and an event [`Self::table_subscription_beyond_pin`] reads (corpus:"LT SN Using Tests", corpus:"LT SN Own Ns Tests",
    /// and the twin-table cells `TwTable*Tests.al`, corpus PR 2378, not pinned yet). The number of twins is not a step. The
    /// second value is whether the pick goes beyond the pin (an assumption).
    /// Then each shape is required by equality:
    /// - a qualified name: the one twin whose namespace is the written one (in a file without a namespace beyond the pin, twin
    ///   access cells, corpus PR 2560) (the reporter's alc 18.1
    ///   compiles `Codeunit::Repro.Copy."Shared Name"` in a file of namespace Repro.Tests, issue 8171;
    ///   corpus:"LT SN Using Tests"/SubscriberViaUsing_PingAlpha, corpus:"LT SN Using Tests"/SubscriberViaUsing_PingBeta, each qualified name, file namespace LT.SN.Tests);
    /// - a plain name in a file with a namespace that exactly one twin has (corpus:"LT SN Own Ns Tests"/SubscriberViaOwnNamespace_PingAlpha, corpus:"LT SN Own Ns Tests"/SubscriberViaOwnNamespace_PingBeta), whatever the
    ///   file's `using`s (corpus:"LT SN Own Using Tests"/SubscriberOwnNamespaceAndUsing_PingAlpha, corpus:"LT SN Own Using Tests"/SubscriberOwnNamespaceAndUsing_PingBeta);
    /// - a plain name in a file with a namespace that no twin has, whose `using`s name the namespace of exactly one twin (issue
    ///   8171, alc 18.1 binds through `using Repro.Copy;` to 51655; corpus:"LT SN Using Tests"/SubscriberViaUsing_PingBeta).
    ///
    /// Not picked: page and other kinds of twins; a twin without a namespace; an id two objects have; a file without a
    /// namespace, for a plain name (alc ignores its `using`s, AL0789, and reports AL0275,
    /// must-not-compile 3171); `using`s of two twins' namespaces
    /// (AL0275, 3172); no `using` of a twin's namespace (AL0118, 3173); two twins in the namespace that decides.
    fn pick_twin(
        &self,
        file: usize,
        kind: ObjKind,
        parts: &[String],
        twins: &[usize],
        sub: &Subscription,
    ) -> Option<(usize, bool)> {
        let kind_measured = match kind {
            ObjKind::Codeunit => true,
            ObjKind::Table => sub.manual && sub.element.trim().trim_matches('\'').is_empty(),
            _ => false,
        };
        let measured = kind_measured && twins.iter().all(|&i| self.objects[i].namespace.is_some());
        let by_id = matches!(parts, [one] if one.parse::<u32>().is_ok());
        if !measured || by_id {
            return None;
        }
        let (object, beyond) = self.twin_named(file, parts, twins)?;
        if kind != ObjKind::Table {
            // A codeunit twin picked beyond the pin: the qualified name of a file without a namespace only.
            return Some((object, parts.len() > 1 && beyond));
        }
        let beyond_pin = self.table_subscription_beyond_pin(object, sub.event)?;
        Some((object, beyond_pin || beyond))
    }

    /// The twin the names of `parts` and of `file` pick, and whether the pick is beyond the pin: the file's own namespace won
    /// over a `using` of another twin's, or a file without a namespace wrote the qualified name.
    fn twin_named(&self, file: usize, parts: &[String], twins: &[usize]) -> Option<(usize, bool)> {
        let in_ns = |ns: &Option<String>| -> Vec<usize> {
            twins
                .iter()
                .copied()
                .filter(|&i| eq_ns(&self.objects[i].namespace, ns))
                .collect()
        };
        let only = |hits: Vec<usize>| -> Option<usize> {
            match hits.as_slice() {
                [one] => Some(*one),
                _ => None,
            }
        };
        // One accessible twin among several visible ones ([`Self::pick_accessible_twin`]).
        if let [one] = twins {
            return Some((*one, false));
        }
        let f = &self.files[file];
        if parts.len() > 1 {
            // A file without a namespace goes beyond the pin (twin access cells, corpus PR 2560: assumed).
            let qualified = only(in_ns(&Some(parts[..parts.len() - 1].join("."))));
            return qualified.map(|o| (o, f.namespace.is_none()));
        }
        let file_ns = Some(f.namespace.clone()?);
        let own = in_ns(&file_ns);
        let used: Vec<usize> = f.usings.iter().flat_map(|u| in_ns(&Some(u.clone()))).collect();
        if !own.is_empty() {
            // The own namespace wins over a `using` of another twin's, for codeunit twins (corpus:"LT SN Own Using Tests") and for
            // table twins (twin-table cells, corpus PR 2378: own TW.Gamma + using TW.Beta binds Gamma; assumed).
            return only(own).map(|o| (o, !used.is_empty()));
        }
        only(used).map(|o| (o, false))
    }

    /// For the picked table twin `object` and the event of the subscription: `None` when the subscription is not one the cells
    /// measured, else whether it goes beyond what the corpus pins. The pin (corpus:"LT SN Using Tests", corpus:"LT SN Own Ns Tests",
    /// their TableSubscriber tests) is an `[IntegrationEvent]` the picked twin itself declares, on a twin without an `Access` property. The
    /// twin-table cells (corpus PR 2378, `TwTable*Tests.al`) add, for any number of twins: `[BusinessEvent]`, `[InternalEvent]`, the system event
    /// `OnAfterInsertEvent` (`Insert(true)`), an event a table extension of the twin declares, and an `Access = Internal` twin.
    /// The twin access cells (corpus PR 2560) add `Access = Public` written out. Other system events, other `Access`
    /// values and an event name that is not exactly one procedure are not measured: BC holds one publisher of a name per
    /// table (a table extension's second one is AL0819, and a second extension app's is rejected at publish).
    fn table_subscription_beyond_pin(&self, object: usize, event: &str) -> Option<bool> {
        let access = self.access(object);
        if let Some(a) = &access
            && !a.eq_ignore_ascii_case("Internal")
            && !a.eq_ignore_ascii_case("Public")
        {
            return None;
        }
        let event = event.trim().trim_matches(|c| c == '\'' || c == '"');
        if event.eq_ignore_ascii_case("OnAfterInsertEvent") {
            return Some(true);
        }
        let named: Vec<(usize, ast::Routine)> = std::iter::once(object)
            .chain(self.extensions_of(object).iter().copied())
            .flat_map(|i| {
                ast::routines_in(self.object_ast(i).syntax())
                    .into_iter()
                    .filter(|r| r.name().eq_ignore_ascii_case(event))
                    .map(move |r| (i, r))
            })
            .collect();
        let [(owner, routine)] = named.as_slice() else {
            return None;
        };
        let attribute = |name: &str| routine.attributes().any(|a| a.name().eq_ignore_ascii_case(name));
        if attribute("BusinessEvent") || attribute("InternalEvent") {
            Some(true)
        } else if attribute("IntegrationEvent") {
            // The pin writes no `Access` property.
            Some(access.is_some() || *owner != object)
        } else {
            None
        }
    }

    /// The objects whose events the subscriber `sub` of a scanned object, written in `file` with an `ObjectType` of `kind`, is
    /// indexed under (`Workspace::subscribers_of`): the compile on demand compiles the subscriber when one of these events is
    /// raised, and a subscriber it did not compile refuses them.
    ///
    /// A constant with another kind's word ([`Self::publisher_by_constant`]): the object with the id, and the objects that only have
    /// the name. The subscriber is not called for the events of those, but it must be compiled for the event load to mark them.
    /// A constant that names no object ([`name_never_used`]): none.
    ///
    /// Else the visible candidates ([`Self::publisher_candidates`]): a plain name or an id under each of them, a qualified name
    /// under those of the written namespace. No twin is picked here: that a subscriber that does not run leaves the other twins'
    /// events alone is not measured.
    pub(super) fn scanned_subscriber_publishers(
        &self,
        file: usize,
        kind: ObjKind,
        sub: &ScannedSubscriber,
    ) -> Vec<usize> {
        let parts = sub.publisher.as_slice();
        match self.publisher_by_constant(file, kind, parts, &sub.word) {
            Some(PublisherRef::ByConstant { object, by_name }) => {
                return std::iter::once(object).chain(by_name).map(|o| o as usize).collect();
            }
            Some(PublisherRef::NotVisible) => return Vec::new(),
            _ => {}
        }
        let candidates = self.publisher_candidates(file, kind, parts);
        if parts.len() < 2 {
            return candidates;
        }
        let ns = Some(parts[..parts.len() - 1].join("."));
        candidates
            .into_iter()
            .filter(|&i| eq_ns(&self.objects[i].namespace, &ns))
            .collect()
    }
}

#[cfg(test)]
mod tests {
    use super::super::{AppKind, AppSource};
    use super::*;

    fn app(id: &str, deps: &[&str], files: &[(&str, &str)]) -> AppSource {
        AppSource {
            id: id.into(),
            name: id.into(),
            dependencies: deps.iter().map(|d| d.to_string()).collect(),
            files: files.iter().map(|(p, s)| (p.to_string(), s.to_string())).collect(),
        }
    }

    type Files<'a> = Vec<(&'a str, &'a str)>;

    const SUB: &str = "codeunit 50 Sub { [EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnX', '', false, false)] \
                       local procedure H() begin end; }";

    /// Twin codeunits `Pub` in namespaces A (app a) and B (app b), and in app s a file with `header` holding [`SUB`]. Dependency
    /// apps a and b are scanned, so `subscribers_of` sees a subscriber there too: `scanned` puts the subscriber in app b's
    /// second file instead.
    fn workspace(header: &str, scanned: bool) -> Workspace {
        let sub = format!("{header}\n{SUB}");
        let (b_files, s_files): (Files, Files) = if scanned {
            (
                vec![("b.al", "namespace B;\ncodeunit 20 Pub { }"), ("bs.al", &sub)],
                vec![],
            )
        } else {
            (
                vec![("b.al", "namespace B;\ncodeunit 20 Pub { }")],
                vec![("s.al", &sub)],
            )
        };
        Workspace::load_apps(
            vec![
                app("s", &["a", "b"], &s_files),
                app("a", &[], &[("a.al", "namespace A;\ncodeunit 10 Pub { }")]),
                app("b", &["a"], &b_files),
            ],
            vec![AppKind::Workspace, AppKind::Dependency, AppKind::Dependency],
            &Default::default(),
        )
    }

    fn ix(ws: &Workspace, id: u32) -> u32 {
        ws.objects.iter().position(|o| o.id == Some(id)).unwrap() as u32
    }

    fn resolve(header: &str, parts: &[&str]) -> (PublisherRef, u32, u32) {
        let ws = workspace(header, false);
        let file = ws.files.iter().position(|f| f.path == "s.al").unwrap();
        let parts: Vec<String> = parts.iter().map(|p| p.to_string()).collect();
        (
            ws.subscriber_publisher(file, ObjKind::Codeunit, &parts, &Subscription::default()),
            ix(&ws, 10),
            ix(&ws, 20),
        )
    }

    #[test]
    fn the_measured_shapes_pick_a_twin() {
        for (header, parts, want_a) in [
            ("namespace S;\nusing B;", &["Pub"][..], false),
            ("namespace A;", &["Pub"][..], true),
            // The own namespace over a `using` (corpus:"LT SN Own Using Tests"/SubscriberOwnNamespaceAndUsing_PingAlpha).
            ("namespace A;\nusing B;", &["Pub"][..], true),
            ("namespace S;\nusing B;", &["A", "Pub"][..], true),
            ("namespace S;\nusing B;", &["B", "Pub"][..], false),
        ] {
            let (got, a, b) = resolve(header, parts);
            let object = if want_a { a } else { b };
            assert_eq!(
                got,
                PublisherRef::Picked {
                    object,
                    twins: vec![a, b]
                },
                "{header:?} {parts:?}"
            );
        }
    }

    const TABLES: (&str, &str) = (
        "namespace A;\ntable 10 Pub { [IntegrationEvent(false, false)] procedure OnX() begin end; }",
        "namespace B;\ntable 20 Pub { [IntegrationEvent(false, false)] procedure OnX() begin end; }",
    );

    /// The pinned table subscription: manual, the `[IntegrationEvent]` both twins declare, an empty element.
    const PING: Subscription = Subscription {
        word: "",
        event: "'OnX'",
        element: "''",
        manual: true,
    };

    fn table_workspace(header: &str, a_src: &str, b_src: &str) -> Workspace {
        let s_src = format!("{header}\n{SUB}");
        Workspace::load_apps(
            vec![
                app("s", &["a", "b"], &[("s.al", &s_src)]),
                app("a", &[], &[("a.al", a_src)]),
                app("b", &["a"], &[("b.al", b_src)]),
            ],
            vec![AppKind::Workspace, AppKind::Dependency, AppKind::Dependency],
            &Default::default(),
        )
    }

    /// The picked twin of `got` and whether it is a [`PublisherRef::PickedAssumed`].
    fn picked(got: &PublisherRef) -> Option<(u32, bool)> {
        match got {
            PublisherRef::Picked { object, .. } => Some((*object, false)),
            PublisherRef::PickedAssumed { object, .. } => Some((*object, true)),
            _ => None,
        }
    }

    /// Table twins `Pub` in namespaces A and B are picked by the shapes of codeunit twins, for the pinned subscription; the own
    /// namespace over a `using` of the other twin is beyond the pin (twin-table cells: own TW.Gamma + using TW.Beta binds Gamma).
    #[test]
    fn table_twins_are_picked_by_the_codeunit_shapes() {
        for (header, parts, want_a, assumed) in [
            ("namespace S;\nusing B;", &["Pub"][..], false, false),
            ("namespace A;", &["Pub"][..], true, false),
            ("namespace A;\nusing B;", &["Pub"][..], true, true),
            ("namespace S;\nusing B;", &["A", "Pub"][..], true, false),
            ("namespace S;\nusing B;", &["B", "Pub"][..], false, false),
        ] {
            let ws = table_workspace(header, TABLES.0, TABLES.1);
            let file = ws.files.iter().position(|f| f.path == "s.al").unwrap();
            let parts: Vec<String> = parts.iter().map(|p| p.to_string()).collect();
            let (a, b) = (ix(&ws, 10), ix(&ws, 20));
            let got = ws.subscriber_publisher(file, ObjKind::Table, &parts, &PING);
            assert_eq!(
                picked(&got),
                Some((if want_a { a } else { b }, assumed)),
                "{header:?} {parts:?} {got:?}"
            );
        }
    }

    /// corpus-pr3005:"EVT KWD Tests"/EventSubscriber_OtherKindWord_TwinName_CodeunitWithTheReportIdIsThePublisher: `Report::Rep`
    /// under ObjectType Codeunit is the codeunit with the report's id, not the codeunit `Rep`. The own word, a word no cell
    /// measures (Query) and a number after the word keep the lookup by name; a report whose id no codeunit has names nothing
    /// (corpus-pr3116:"EVT EVR Row Tests"/EventSubscriber_ReportConstantAsCodeunit_BindsDependencyCodeunitOfThatId), and for
    /// the other pairs, which no cell measures, keeps the lookup by name.
    #[test]
    fn a_constant_with_another_kinds_word_is_only_an_id() {
        let objects = "codeunit 10 Pub { }\ncodeunit 20 Rep { }\ncodeunit 30 Alone { }\nreport 10 Rep { }\n\
                       report 40 Alone { }\nquery 10 Rep { }\ncodeunit 50 Same { }\nreport 50 Same { }\n\
                       codeunit 70 Sheet { }\npage 80 Sheet { }\n";
        let ws = Workspace::load_apps(
            vec![app("s", &[], &[("s.al", objects)])],
            vec![AppKind::Workspace],
            &Default::default(),
        );
        let codeunit = |id: u32| {
            let found = ws
                .objects
                .iter()
                .position(|o| o.kind == ObjKind::Codeunit && o.id == Some(id));
            found.unwrap() as u32
        };
        // The codeunit that has the report's name is the other reading: not called, and marked by the event load.
        let by_constant = || PublisherRef::ByConstant {
            object: codeunit(10),
            by_name: vec![codeunit(20)],
        };
        for (word, name, want) in [
            ("Report", "Rep", by_constant()),
            ("report", "Rep", by_constant()),
            ("Report", "Same", PublisherRef::Only(codeunit(50))),
            ("Codeunit", "Rep", PublisherRef::Only(codeunit(20))),
            ("Query", "Rep", PublisherRef::Only(codeunit(20))),
            ("Report", "10", PublisherRef::Only(codeunit(10))),
            ("Report", "Alone", PublisherRef::NotVisible),
            // A report of that name only, for a pair no cell measures: the codeunit of the name, as before.
            ("Page", "Sheet", PublisherRef::Only(codeunit(70))),
        ] {
            let sub = Subscription { word, ..PING };
            let got = ws.subscriber_publisher(0, ObjKind::Codeunit, &[name.to_string()], &sub);
            assert_eq!(got, want, "{word}::{name}");
        }
        // The scan index follows: no object is demanded for a constant that names no object.
        let scanned = |name: &str| ScannedSubscriber {
            publisher: vec![name.to_string()],
            word: "report".into(),
            publisher_kind: "codeunit".into(),
            event: "OnX".into(),
            element: String::new(),
            offset: 0,
        };
        assert!(
            ws.scanned_subscriber_publishers(0, ObjKind::Codeunit, &scanned("Alone"))
                .is_empty()
        );
    }

    /// Twin access cells, corpus PR 2560: beyond the pin, so through the assumption.
    #[test]
    fn a_qualified_name_in_a_file_without_a_namespace_picks_the_named_twin() {
        for (parts, want_a) in [(&["A", "Pub"][..], true), (&["B", "Pub"][..], false)] {
            let (got, a, b) = resolve("", parts);
            assert_eq!(
                picked(&got),
                Some((if want_a { a } else { b }, true)),
                "{parts:?} {got:?}"
            );
        }
    }

    #[test]
    fn every_other_shape_picks_none() {
        for (header, parts) in [
            ("", &["Pub"][..]),
            ("using B;", &["Pub"][..]),
            ("namespace S;", &["Pub"][..]),
            ("namespace S;\nusing A;\nusing B;", &["Pub"][..]),
            ("namespace S;", &["C", "Pub"][..]),
        ] {
            let (got, a, b) = resolve(header, parts);
            assert_eq!(got, PublisherRef::Unpicked(vec![a, b]), "{header:?} {parts:?}");
        }
        // Twins the probe did not measure, in the shapes that pick between two namespaced codeunits: a twin without a namespace,
        // and page twins; table twins in the shapes that pick none between codeunits.
        let global = "codeunit 10 Pub { }";
        let cu_b = "namespace B;\ncodeunit 20 Pub { }";
        let (tab_a, tab_b) = TABLES;
        let (page_a, page_b) = ("namespace A;\npage 10 Pub { }", "namespace B;\npage 20 Pub { }");
        for (a_src, b_src, kind, header, parts) in [
            (global, cu_b, ObjKind::Codeunit, "namespace S;\nusing B;", &["Pub"][..]),
            (global, cu_b, ObjKind::Codeunit, "namespace B;", &["Pub"][..]),
            (global, cu_b, ObjKind::Codeunit, "namespace S;", &["B", "Pub"][..]),
            (global, cu_b, ObjKind::Codeunit, "", &["Pub"][..]),
            (tab_a, tab_b, ObjKind::Table, "", &["Pub"][..]),
            (
                tab_a,
                tab_b,
                ObjKind::Table,
                "namespace S;\nusing A;\nusing B;",
                &["Pub"][..],
            ),
            (page_a, page_b, ObjKind::Page, "namespace S;\nusing B;", &["Pub"][..]),
            (page_a, page_b, ObjKind::Page, "", &["B", "Pub"][..]),
        ] {
            let ws = Workspace::load_apps(
                vec![
                    app("s", &["a", "b"], &[("s.al", &format!("{header}\n{SUB}"))]),
                    app("a", &[], &[("a.al", a_src)]),
                    app("b", &["a"], &[("b.al", b_src)]),
                ],
                vec![AppKind::Workspace, AppKind::Dependency, AppKind::Dependency],
                &Default::default(),
            );
            let file = ws.files.iter().position(|f| f.path == "s.al").unwrap();
            let parts: Vec<String> = parts.iter().map(|p| p.to_string()).collect();
            let (a, b) = (ix(&ws, 10), ix(&ws, 20));
            assert_eq!(
                ws.subscriber_publisher(file, kind, &parts, &PING),
                PublisherRef::Unpicked(vec![a, b]),
                "{a_src:?} {header:?} {parts:?}"
            );
        }
    }

    /// A table subscription other than the measured ones picks none, in a file that would pick: a system event other than
    /// `OnAfterInsertEvent`, an event the picked twin does not declare, a procedure that is no event, a static subscriber, an
    /// element and an `Access` value other than `Internal` and `Public`.
    #[test]
    fn an_unmeasured_table_subscription_picks_none() {
        let (a_src, b_src) = TABLES;
        let no_event_a = "namespace A;\ntable 10 Pub { procedure OnX() begin end; }";
        let local_a = "namespace A;\ntable 10 Pub { Access = Local; [IntegrationEvent(false, false)] procedure OnX() begin end; }";
        for (a, sub) in [
            (
                a_src,
                Subscription {
                    event: "OnAfterModifyEvent",
                    ..PING
                },
            ),
            (no_event_a, PING),
            (local_a, PING),
            (a_src, Subscription { manual: false, ..PING }),
            (a_src, Subscription { element: "'F'", ..PING }),
        ] {
            let ws = table_workspace("namespace A;", a, b_src);
            let file = ws.files.iter().position(|f| f.path == "s.al").unwrap();
            let got = ws.subscriber_publisher(file, ObjKind::Table, &["Pub".to_string()], &sub);
            assert!(matches!(got, PublisherRef::Unpicked(_)), "{sub:?} {got:?}");
        }
    }

    /// The pick reads the picked twin only, so the number of twins is no step (twin-table cells: three and four twins). With a
    /// third twin, an `Internal` one that declares no event, the pinned subscription is still a [`PublisherRef::Picked`]; the
    /// system event `OnAfterInsertEvent`, a table extension's event, a `[BusinessEvent]` and an `Internal` picked twin are
    /// [`PublisherRef::PickedAssumed`] (twin-table cells, corpus PR 2378).
    #[test]
    fn table_twins_are_picked_at_any_count_and_the_cells_beyond_the_pin_are_assumed() {
        let (a_src, b_src) = TABLES;
        let business_a = "namespace A;\ntable 10 Pub { [BusinessEvent(false)] procedure OnX() begin end; }";
        let raised_internally = "namespace A;\ntable 10 Pub { [InternalEvent(false)] procedure OnX() begin end; }";
        let internal_a = "namespace A;\ntable 10 Pub { Access = Internal; [IntegrationEvent(false, false)] procedure OnX() begin end; }";
        let public_a = "namespace A;\ntable 10 Pub { Access = Public; [IntegrationEvent(false, false)] procedure OnX() begin end; }";
        let third = [(
            "c.al",
            "namespace C;\ntable 30 Pub { Access = Internal; procedure Other() begin end; }",
        )];
        let ext = [(
            "e.al",
            "namespace A;\ntableextension 40 PubExt extends Pub { [IntegrationEvent(false, false)] procedure OnExt() begin end; }",
        )];
        for (a_src, sub, extra, assumed) in [
            (a_src, PING, &third[..], false),
            (
                a_src,
                Subscription {
                    event: "OnAfterInsertEvent",
                    ..PING
                },
                &third[..],
                true,
            ),
            (
                a_src,
                Subscription {
                    event: "'OnExt'",
                    ..PING
                },
                &ext[..],
                true,
            ),
            (business_a, PING, &third[..], true),
            (internal_a, PING, &third[..], true),
            (public_a, PING, &third[..], true),
            (raised_internally, PING, &third[..], true),
        ] {
            let mut ws = Workspace::load_apps(
                vec![
                    app("s", &["a", "b", "c"], &[("s.al", &format!("namespace A;\n{SUB}"))]),
                    app("a", &[], &[("a.al", a_src)]),
                    app("b", &["a"], &[("b.al", b_src)]),
                    app("c", &["a"], extra),
                ],
                vec![
                    AppKind::Workspace,
                    AppKind::Dependency,
                    AppKind::Dependency,
                    AppKind::Dependency,
                ],
                &Default::default(),
            );
            // The twin-table cell of an `Internal` twin: app a grants the subscriber's app its internals.
            ws.internals_granted.extend([("a".into(), "s".into())]);
            let file = ws.files.iter().position(|f| f.path == "s.al").unwrap();
            let got = ws.subscriber_publisher(file, ObjKind::Table, &["Pub".to_string()], &sub);
            assert_eq!(picked(&got), Some((ix(&ws, 10), assumed)), "{sub:?} {got:?}");
        }
    }

    /// The twin `s` cannot access: `Access = Internal` in app a, which grants nothing.
    const CLOSED: &str =
        "namespace A;\ntable 10 Pub { Access = Internal; [IntegrationEvent(false, false)] procedure OnX() begin end; }";

    /// Twin access cells, corpus PR 2560: whatever the public twin's subscription is, the closed twin is never the answer.
    /// `Access = Public` written out is the default.
    #[test]
    fn a_left_out_twin_is_never_bound() {
        let public = "namespace B;\ntable 20 Pub { Access = Public; [IntegrationEvent(false, false)] procedure OnX() begin end; }";
        let bare = "namespace B;\ntable 20 Pub { }";
        let plain = "namespace B;\ntable 20 Pub { procedure OnX() begin end; }";
        let ext = |id: u32, event: &str| {
            format!(
                "namespace E{id};\nusing B;\ntableextension {id} X{id} extends Pub {{ [{event}] procedure OnX() begin end; }}"
            )
        };
        // Two apps cannot both declare it on BC (publish rejects the second); the runner loads them, and picks no twin.
        let twice = [
            ext(30, "IntegrationEvent(false, false)"),
            ext(40, "BusinessEvent(false)"),
        ];
        for (header, b_src, exts, served) in [
            ("namespace A;\nusing B;", public, None, true),
            ("namespace S;\nusing A;\nusing B;", public, None, true),
            ("", public, None, true),
            ("namespace A;\nusing B;", bare, Some(&twice), false),
            ("namespace A;\nusing B;", bare, None, false),
            ("namespace A;\nusing B;", plain, None, false),
            // The file's names reach the closed twin only (alc: AL0161).
            ("namespace A;", public, None, false),
        ] {
            let s_src = format!("{header}\n{SUB}");
            let ext_src = |i: usize| exts.map(|e| e[i].as_str()).unwrap_or("");
            let ws = Workspace::load_apps(
                vec![
                    app("s", &["a", "b", "e", "f"], &[("s.al", &s_src)]),
                    app("a", &[], &[("a.al", CLOSED)]),
                    app("b", &[], &[("b.al", b_src)]),
                    app("e", &["b"], &[("e.al", ext_src(0))]),
                    app("f", &["b"], &[("f.al", ext_src(1))]),
                ],
                vec![
                    AppKind::Workspace,
                    AppKind::Dependency,
                    AppKind::Dependency,
                    AppKind::Dependency,
                    AppKind::Dependency,
                ],
                &Default::default(),
            );
            let file = ws.files.iter().position(|f| f.path == "s.al").unwrap();
            let got = ws.subscriber_publisher(file, ObjKind::Table, &["Pub".to_string()], &PING);
            let public_twin = served.then(|| (ix(&ws, 20), true));
            assert_eq!(picked(&got), public_twin, "{header:?} {b_src:?} {got:?}");
        }
    }

    #[test]
    fn a_name_one_visible_object_has_is_that_object() {
        let (got, a, _) = resolve("namespace S;", &["10"]);
        assert_eq!(got, PublisherRef::Only(a));
        let (got, ..) = resolve("namespace S;", &["Missing"]);
        assert_eq!(got, PublisherRef::NotVisible);
        // App a sees only its own Pub: no twin from there.
        let ws = workspace("", false);
        let file = ws.files.iter().position(|f| f.path == "a.al").unwrap();
        assert_eq!(
            ws.subscriber_publisher(file, ObjKind::Codeunit, &["Pub".to_string()], &Subscription::default()),
            PublisherRef::Only(ix(&ws, 10))
        );
    }

    /// A subscriber that is not compiled: a plain name stays under every twin, a qualified one under its twin only, as by the
    /// written name.
    #[test]
    fn a_scanned_subscriber_is_indexed_as_by_its_written_name() {
        let ws = workspace("namespace A;", true);
        let (a, b) = (ix(&ws, 10) as usize, ix(&ws, 20) as usize);
        let sub = ws.objects.iter().position(|o| o.name == "Sub").unwrap();
        assert_eq!(ws.subscribers_of(a), [(sub, 0)]);
        assert_eq!(ws.subscribers_of(b), [(sub, 0)]);
        let qualified = Workspace::load_apps(
            vec![
                app("a", &[], &[("a.al", "namespace A;\ncodeunit 10 Pub { }")]),
                app(
                    "b",
                    &["a"],
                    &[
                        ("b.al", "namespace B;\ncodeunit 20 Pub { }"),
                        ("bs.al", &SUB.replace("Codeunit::Pub", "Codeunit::A.Pub")),
                    ],
                ),
            ],
            vec![AppKind::Dependency, AppKind::Dependency],
            &Default::default(),
        );
        let sub = qualified.objects.iter().position(|o| o.name == "Sub").unwrap();
        assert_eq!(qualified.subscribers_of(ix(&qualified, 10) as usize), [(sub, 0)]);
        assert!(qualified.subscribers_of(ix(&qualified, 20) as usize).is_empty());
    }
}
