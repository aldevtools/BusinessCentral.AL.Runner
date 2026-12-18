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

/// What an `[EventSubscriber]` subscribes with besides the publisher: the part of the subscription that a table twin's pick
/// depends on (the TableSubscriber tests of SnUsingTests.al:81/:96 and SnOwnNamespaceTests.al:65/:80, corpus 245ca3a4b, the next pin, measure a manual subscriber, an event the table declares
/// with `[IntegrationEvent]`, and an empty element).
#[derive(Debug, Clone, Copy, Default)]
pub struct Subscription<'a> {
    /// The event name as written (an identifier or a quoted text).
    pub event: &'a str,
    /// The element argument as written.
    pub element: &'a str,
    /// The subscriber's codeunit has `EventSubscriberInstance = Manual`.
    pub manual: bool,
}

impl Workspace {
    /// What the publisher name `parts` (namespace segments and name, or one numeric id) of kind `kind` names from `file`, as indexes
    /// into `objects` (the indexes of the program the compile makes).
    ///
    /// The candidates are [`Self::publisher_candidates`]. None: [`PublisherRef::NotVisible`]. One: [`PublisherRef::Only`].
    /// Several: [`PublisherRef::Picked`] when [`Self::pick_twin`] names one, else [`PublisherRef::Unpicked`].
    pub fn subscriber_publisher(
        &self,
        file: usize,
        kind: ObjKind,
        parts: &[String],
        sub: &Subscription,
    ) -> PublisherRef {
        let twins = self.publisher_candidates(file, kind, parts);
        let index = |i: usize| i as u32;
        match twins.as_slice() {
            [] => PublisherRef::NotVisible,
            [one] => PublisherRef::Only(index(*one)),
            _ => {
                let all = twins.iter().copied().map(index).collect();
                match self.pick_twin(file, kind, parts, &twins, sub) {
                    Some(object) => PublisherRef::Picked {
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
        self.without_moved_stubs(None, visible)
    }

    /// The one of `twins` that the publisher name `parts`, written in `file`, names; `None` outside the measured shapes. The
    /// shapes are measured on codeunit twins that each have a namespace (events/subscriber-namespace/: two
    /// codeunits "Shared Name" in namespaces of two apps), so `kind` must be `Codeunit` and every twin must have a namespace.
    /// Table twins are picked by the same shapes, for the subscription the table cells measure: a manual subscriber, an empty
    /// element and an event [`Self::table_event_measured`] names (corpus:"LT SN Using Tests", corpus:"LT SN Own Ns Tests", and the
    /// twin-table cells `TwTable*Tests.al`, not pinned yet), whatever the number of twins.
    /// Then each shape is required by equality:
    /// - a qualified name in a file with a namespace: the one twin whose namespace is the written one (the reporter's alc 18.1
    ///   compiles `Codeunit::Repro.Copy."Shared Name"` in a file of namespace Repro.Tests, issue 8171;
    ///   corpus:"LT SN Using Tests"/SubscriberViaUsing_PingAlpha, corpus:"LT SN Using Tests"/SubscriberViaUsing_PingBeta, each qualified name, file namespace LT.SN.Tests);
    /// - a plain name in a file with a namespace that exactly one twin has (corpus:"LT SN Own Ns Tests"/SubscriberViaOwnNamespace_PingAlpha, corpus:"LT SN Own Ns Tests"/SubscriberViaOwnNamespace_PingBeta), whatever the
    ///   file's `using`s (corpus:"LT SN Own Using Tests"/SubscriberOwnNamespaceAndUsing_PingAlpha, corpus:"LT SN Own Using Tests"/SubscriberOwnNamespaceAndUsing_PingBeta);
    /// - a plain name in a file with a namespace that no twin has, whose `using`s name the namespace of exactly one twin (issue
    ///   8171, alc 18.1 binds through `using Repro.Copy;` to 51655; corpus:"LT SN Using Tests"/SubscriberViaUsing_PingBeta).
    ///
    /// Not picked: page and other kinds of twins; a twin without a namespace; an id two objects have; a file without a
    /// namespace, for a qualified name (not measured) and a plain one (alc ignores its `using`s, AL0789, and reports AL0275,
    /// must-not-compile 3171); `using`s of two twins' namespaces
    /// (AL0275, 3172); no `using` of a twin's namespace (AL0118, 3173); two twins in the namespace that decides.
    fn pick_twin(
        &self,
        file: usize,
        kind: ObjKind,
        parts: &[String],
        twins: &[usize],
        sub: &Subscription,
    ) -> Option<usize> {
        self.pick_twin_by_names(file, kind, parts, twins, sub)
            .filter(|&object| kind != ObjKind::Table || self.table_event_measured(object, sub.event))
    }

    /// The twin the names of `parts` and of `file` pick, before the event of a table twin is read ([`Self::pick_twin`]).
    fn pick_twin_by_names(
        &self,
        file: usize,
        kind: ObjKind,
        parts: &[String],
        twins: &[usize],
        sub: &Subscription,
    ) -> Option<usize> {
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
        let f = &self.files[file];
        let file_ns = Some(f.namespace.clone()?);
        if parts.len() > 1 {
            return only(in_ns(&Some(parts[..parts.len() - 1].join("."))));
        }
        let own = in_ns(&file_ns);
        if !own.is_empty() {
            // The own namespace wins over a `using` of another twin's, for codeunit twins (corpus:"LT SN Own Using Tests") and for
            // table twins (corpus PR for twin tables, TwTable own-namespace-plus-using cells: own TW.Gamma + using TW.Beta binds Gamma).
            return only(own);
        }
        only(f.usings.iter().flat_map(|u| in_ns(&Some(u.clone()))).collect())
    }

    /// Whether the event of a subscription to table `object` is a measured one. The twin tests measure a manual subscriber, an empty
    /// element and, for every number of twins, the events: a custom event the table declares (`[IntegrationEvent]` or
    /// `[BusinessEvent]`, raised from a procedure or from the table's `OnInsert` trigger), a custom event a table extension of the
    /// table declares (raised from a procedure or from the extension's `OnInsert`), and the system event `OnAfterInsertEvent` of
    /// `Insert(true)` (corpus PR for the twin tables, `TwTable*Tests.al`; the cells are still local). The twins' `Access`
    /// property is not read: an Internal twin of an app that makes its internals visible behaves like any other. Other system
    /// events, static subscribers and a twin that only a third app reaches are not measured and stay unpicked.
    fn table_event_measured(&self, object: usize, event: &str) -> bool {
        let event = event.trim().trim_matches(|c| c == '\'' || c == '"');
        if event.eq_ignore_ascii_case("OnAfterInsertEvent") {
            return true;
        }
        let named: Vec<ast::Routine> = std::iter::once(object)
            .chain(self.extensions_of(object).iter().copied())
            .flat_map(|i| ast::routines_in(self.object_ast(i).syntax()))
            .filter(|r| r.name().eq_ignore_ascii_case(event))
            .collect();
        let [routine] = named.as_slice() else { return false };
        routine.attributes().any(|a| {
            let n = a.name();
            n.eq_ignore_ascii_case("IntegrationEvent") || n.eq_ignore_ascii_case("BusinessEvent")
        })
    }

    /// The objects whose events a subscriber of a scanned object with publisher name `parts`, written in `file`, is indexed under
    /// (`Workspace::subscribers_of`, which the subscribers that are not compiled come from). Such a subscriber does not run: an
    /// event of an object it is indexed under is refused. As the index by written name did, among the visible candidates
    /// ([`Self::publisher_candidates`]): a plain name or an id under each of them, a qualified name under those of the written
    /// namespace. No twin is picked here: that a subscriber that does not run leaves the other twins' events alone is not
    /// measured.
    pub(super) fn scanned_subscriber_publishers(&self, file: usize, kind: ObjKind, parts: &[String]) -> Vec<usize> {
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
        "namespace B;\ntable 20 Pub { [BusinessEvent(false)] procedure OnX() begin end; }",
    );

    /// The measured table subscription: manual, the event both twins declare, an empty element.
    const PING: Subscription = Subscription {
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

    /// Table twins `Pub` in namespaces A and B are picked by the shapes of codeunit twins, for the measured subscription only.
    #[test]
    fn table_twins_are_picked_by_the_codeunit_shapes() {
        for (header, parts, want_a) in [
            ("namespace S;\nusing B;", &["Pub"][..], false),
            ("namespace A;", &["Pub"][..], true),
            // The own namespace over a `using` of another twin's (twin-table cells: own TW.Gamma + using TW.Beta binds Gamma).
            ("namespace A;\nusing B;", &["Pub"][..], true),
            ("namespace S;\nusing B;", &["A", "Pub"][..], true),
            ("namespace S;\nusing B;", &["B", "Pub"][..], false),
        ] {
            let ws = table_workspace(header, TABLES.0, TABLES.1);
            let file = ws.files.iter().position(|f| f.path == "s.al").unwrap();
            let parts: Vec<String> = parts.iter().map(|p| p.to_string()).collect();
            let (a, b) = (ix(&ws, 10), ix(&ws, 20));
            assert_eq!(
                ws.subscriber_publisher(file, ObjKind::Table, &parts, &PING),
                PublisherRef::Picked {
                    object: if want_a { a } else { b },
                    twins: vec![a, b]
                },
                "{header:?} {parts:?}"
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
            // A qualified name in a file without a namespace: the probe's qualified subscribers sit in a file with one.
            ("", &["A", "Pub"][..]),
            ("", &["B", "Pub"][..]),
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
            (tab_a, tab_b, ObjKind::Table, "", &["A", "Pub"][..]),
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

    /// A table subscription other than the measured one picks none, in a file that would pick: a system event other than
    /// `OnAfterInsertEvent`, an event the picked twin does not declare, a static subscriber and an element.
    #[test]
    fn an_unmeasured_table_subscription_picks_none() {
        let (a_src, b_src) = TABLES;
        let no_event_a = "namespace A;\ntable 10 Pub { procedure OnX() begin end; }";
        for (a, sub) in [
            (a_src, Subscription { event: "OnAfterModifyEvent", ..PING }),
            (no_event_a, PING),
            (a_src, Subscription { manual: false, ..PING }),
            (a_src, Subscription { element: "'F'", ..PING }),
        ] {
            let ws = table_workspace("namespace A;", a, b_src);
            let file = ws.files.iter().position(|f| f.path == "s.al").unwrap();
            let got = ws.subscriber_publisher(file, ObjKind::Table, &["Pub".to_string()], &sub);
            assert!(matches!(got, PublisherRef::Unpicked(_)), "{sub:?} {got:?}");
        }
    }

    /// The pick reads the picked twin only, whatever the number of twins, an `Access` property, the kind of event attribute and
    /// whether the other twins declare the event (twin-table cells: four twins, an Internal twin, a table extension event, the
    /// system event `OnAfterInsertEvent`).
    #[test]
    fn table_twins_are_picked_at_any_count_and_for_every_measured_event() {
        let (a_src, b_src) = TABLES;
        let third = [(
            "c.al",
            "namespace C;\ntable 30 Pub { Access = Internal; procedure Other() begin end; }",
        )];
        let ext = [(
            "e.al",
            "namespace A;\ntableextension 40 PubExt extends Pub { [IntegrationEvent(false, false)] procedure OnExt() begin end; }",
        )];
        for (sub, extra) in [
            (PING, &third[..]),
            (Subscription { event: "OnAfterInsertEvent", ..PING }, &third[..]),
            (Subscription { event: "'OnExt'", ..PING }, &ext[..]),
        ] {
            let ws = Workspace::load_apps(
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
            let file = ws.files.iter().position(|f| f.path == "s.al").unwrap();
            let got = ws.subscriber_publisher(file, ObjKind::Table, &["Pub".to_string()], &sub);
            assert!(
                matches!(got, PublisherRef::Picked { object, .. } if object == ix(&ws, 10)),
                "{sub:?} {got:?}"
            );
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
