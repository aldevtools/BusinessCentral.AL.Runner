//! The entry points of the code outside Microsoft's dependency apps, and the sequences the bodies behind them take.
//!
//! Microsoft's code and the platform reach a routine of an app under test, or of another publisher's app, only through
//! an entry point: a subscriber to an event that Microsoft's code or the platform raises, a trigger (of a table, page
//! or report, of an extension of one of Microsoft's, the OnRun of a codeunit run by an id), or a procedure of a
//! codeunit that implements an interface. So one question answers "can code of these apps behind any Microsoft routine
//! take a number of these sequences" for every test codeunit: whether a body of these apps in the reach of all entry
//! points holds a `NumberSequence` call that can change one (`not_run_link::can_change_sequences`). A call inside one
//! of Microsoft's routines is not counted (runner issue 11142). Entry: [`ReachIndex::own_entries_take`].

use super::*;

impl ReachIndex {
    /// Whether object `o` is of one of Microsoft's dependency apps.
    fn microsofts(lowered: &Lowered, o: usize) -> bool {
        let head = lowered.program.objects.heads().get(o);
        let app = head.and_then(|h| lowered.program.apps.get(h.app as usize));
        app.is_some_and(|a| a.dependency && al_ir::is_microsoft_publisher(&a.publisher))
    }

    /// Whether `head` is a codeunit whose triggers no database event starts: one with `Subtype = Install` or
    /// `Subtype = Upgrade` (the platform runs its triggers when the app is installed or upgraded), or with
    /// `Subtype = Test`. The last is a limit of assumption `disabled-test-sequence-next-codeunit`, not a fact: a
    /// Microsoft routine behind a database event that runs a test codeunit by an id is not followed.
    fn triggers_not_entered(head: &al_ir::ObjectHead) -> bool {
        let subtype = head.properties.iter().find(|(k, _)| k.eq_ignore_ascii_case("Subtype"));
        head.kind == ObjKind::Codeunit
            && subtype.is_some_and(|(_, v)| {
                ["Install", "Upgrade", "Test"]
                    .iter()
                    .any(|s| v.trim().eq_ignore_ascii_case(s))
            })
    }

    /// The entry points: of every object outside Microsoft's dependency apps, its triggers (but
    /// [`ReachIndex::triggers_not_entered`]), its procedures when it is a
    /// codeunit that lists an interface after `implements`, and its subscribers to an event that a routine of one of
    /// Microsoft's dependency apps declares or that no routine declares (the platform raises it: the events of
    /// `Global Triggers`, of a table's and a page's triggers, of the company open). A subscriber to an event that such
    /// an object itself declares is none: only its own code raises it, and the reach of an entry point follows that.
    pub(crate) fn own_entry_points(&self, events: &al_vm::events::Registry, lowered: &Lowered) -> Vec<(usize, usize)> {
        let objs = &lowered.program.objects;
        let mut declared_own = HashSet::new();
        for (&(o, _), p) in &events.publishers {
            if !Self::microsofts(lowered, o) {
                declared_own.insert((p.object, p.event.as_str()));
            }
        }
        let mut entries = Vec::new();
        for (key, subs) in &events.subscribers {
            let raised_outside = !declared_own.contains(&(key.0, key.1.as_str()));
            let own = subs.iter().filter(|s| !Self::microsofts(lowered, s.object));
            entries.extend(own.filter(|_| raised_outside).map(|s| (s.object, s.routine)));
        }
        for (o, head) in objs.heads().iter().enumerate() {
            if Self::microsofts(lowered, o) || head.uncompiled {
                continue;
            }
            let implements =
                head.kind == ObjKind::Codeunit && head.properties.iter().any(|(k, _)| k == al_ir::IMPLEMENTS_INTERFACE);
            let triggers = !Self::triggers_not_entered(head);
            let routines = objs[o].routines.iter().enumerate();
            entries.extend(
                routines
                    .filter(|(_, rt)| implements || triggers && rt.is_trigger)
                    .map(|(r, _)| (o, r)),
            );
        }
        entries.sort_unstable();
        entries.dedup();
        entries
    }

    /// Whether a body outside Microsoft's dependency apps in the reach of the entry points
    /// ([`ReachIndex::own_entry_points`]) holds a `NumberSequence` call that can change one of the sequences `followed`
    /// (company, name): a call with a constant name takes that sequence, a call with any other name can take each. The
    /// bodies are collected once per engine. A part of that reach that is not known does not count: what it can lead
    /// to outside Microsoft's dependency apps is an entry point again.
    pub(crate) fn own_entries_take(
        &self,
        events: &al_vm::events::Registry,
        lowered: &Lowered,
        followed: &BTreeSet<(String, String)>,
    ) -> bool {
        let taken = self.own_entries_taken.get_or_init(|| {
            let mut walk = Walk::new(events, lowered, self);
            // As `union_reach_facts_without_database_events`: the subscribers of ours are entry points themselves.
            walk.global_triggers = true;
            walk.facts = false;
            walk.visited = Some(Vec::new());
            walk.stack = self.own_entry_points(events, lowered);
            walk.run(&|_| false);
            let own = walk
                .visited
                .into_iter()
                .flatten()
                .filter(|&(o, _)| !Self::microsofts(lowered, o));
            let bodies = own.filter_map(|(o, r)| self.summary(events, lowered, o, r));
            bodies.flat_map(|s| s.sequences_taken.iter().cloned()).collect()
        });
        taken.iter().any(|name| match name {
            Some(name) => followed.iter().any(|(_, f)| f.eq_ignore_ascii_case(name)),
            None => true,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::super::tests::{lowered, routine};
    use super::*;

    /// `src` with the objects named in `own` in a partner's app and the others in an app of `(dependency, publisher)`.
    fn program(src: &str, own: &[&str], dependency: bool, publisher: &str) -> (Lowered, al_vm::events::Registry) {
        let mut l = lowered(src);
        let program = std::sync::Arc::get_mut(&mut l.program).expect("unshared");
        let app = |dependency, publisher: &str| al_ir::AppInfo {
            dependency,
            publisher: publisher.into(),
            ..Default::default()
        };
        program.apps = vec![app(dependency, publisher), app(false, "Partner")];
        for i in 0..program.objects.heads().len() {
            program.objects[i].app = u32::from(own.contains(&program.objects[i].name.as_str())) as _;
        }
        let events = al_vm::events::Registry::build(&l.program);
        (l, events)
    }

    const SRC: &str = r#"
        interface Shape { procedure Area(); }
        table 18 Customer { fields { field(1; K; Integer) { } } }
        codeunit 49 GlobalTriggerManagement {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
            local procedure Base(RecRef: RecordRef) var C: Record Customer; Id: Integer;
            begin OnAfterOnDatabaseInsert(); C.Insert(true); Codeunit.Run(Id); end;
            [IntegrationEvent(false, false)] local procedure OnAfterOnDatabaseInsert() begin end; }
        table 50100 OwnRow { fields { field(1; K; Integer) { } }
            trigger OnInsert() begin end; }
        tableextension 50101 CustExt extends Customer { trigger OnAfterInsert() begin end; }
        codeunit 50102 ByRunTimeId { trigger OnRun() begin Helper(); end;
            procedure Helper() begin OnOwn(); end;
            [IntegrationEvent(false, false)] local procedure OnOwn() begin end; }
        codeunit 50103 Square implements Shape { procedure Area() begin end; }
        codeunit 50104 Inst { Subtype = Install; trigger OnInstallAppPerCompany() begin end; }
        codeunit 50105 Upg { Subtype = Upgrade; trigger OnUpgradePerCompany() begin end; }
        codeunit 50107 Suite { Subtype = Test; trigger OnRun() begin end; }
        codeunit 50108 Draws { procedure Draw() begin NumberSequence.Next('S'); end; }
        codeunit 50106 Log {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
            local procedure Direct(RecRef: RecordRef) begin end;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::GlobalTriggerManagement, 'OnAfterOnDatabaseInsert', '', false, false)]
            local procedure BehindCodeunit49() begin end;
            [EventSubscriber(ObjectType::Table, Database::Customer, 'OnAfterInsertEvent', '', false, false)]
            local procedure BehindMicrosoftsInsert(var Rec: Record Customer) begin end;
            [EventSubscriber(ObjectType::Table, Database::OwnRow, 'OnAfterInsertEvent', '', false, false)]
            local procedure BehindRecordRefInsert(var Rec: Record OwnRow) begin end;
            [EventSubscriber(ObjectType::Codeunit, Codeunit::ByRunTimeId, 'OnOwn', '', false, false)]
            local procedure OwnEvent() begin end; }"#;
    const OWN: [&str; 8] = [
        "OwnRow",
        "CustExt",
        "ByRunTimeId",
        "Square",
        "Log",
        "Inst",
        "Upg",
        "Suite",
    ];

    // Each way Microsoft's code reaches a routine of another app is an entry point; a routine of Microsoft's dependency
    // apps is none, and neither is a procedure or a subscriber that only the app's own code reaches.
    #[test]
    fn own_entry_points_are_what_microsofts_code_and_the_platform_can_reach() {
        for (dependency, publisher, microsofts) in [
            (true, "Microsoft", true),
            (false, "Microsoft", false),
            (true, "Partner", false),
        ] {
            let (l, events) = program(SRC, &OWN, dependency, publisher);
            let entries = ReachIndex::new(&events, &l).own_entry_points(&events, &l);
            for (object, name) in [
                ("Log", "Direct"),
                ("Log", "BehindMicrosoftsInsert"),
                ("Log", "BehindRecordRefInsert"),
                ("OwnRow", "OnInsert"),
                ("CustExt", "OnAfterInsert"),
                ("ByRunTimeId", "OnRun"),
                ("Square", "Area"),
            ] {
                assert!(
                    entries.contains(&routine(&l, object, name)),
                    "{name} {dependency} {publisher}"
                );
            }
            // No database event starts an install or upgrade trigger; the OnRun of a test codeunit is the named limit.
            for (object, name) in [
                ("ByRunTimeId", "Helper"),
                ("Log", "OwnEvent"),
                ("Inst", "OnInstallAppPerCompany"),
                ("Upg", "OnUpgradePerCompany"),
                ("Suite", "OnRun"),
            ] {
                assert!(
                    !entries.contains(&routine(&l, object, name)),
                    "{name} {dependency} {publisher}"
                );
            }
            // Codeunit 49 in an app that is not one of Microsoft's dependency apps: its subscriber is an entry point,
            // and the event it declares is raised by that app's own code.
            let base = routine(&l, "GlobalTriggerManagement", "Base");
            assert_eq!(!entries.contains(&base), microsofts, "Base {dependency} {publisher}");
            let behind = routine(&l, "Log", "BehindCodeunit49");
            assert_eq!(
                entries.contains(&behind),
                microsofts,
                "BehindCodeunit49 {dependency} {publisher}"
            );
        }
    }

    fn takes(src: &str, own: &[&str], followed: &str) -> bool {
        let (l, events) = program(src, own, true, "Microsoft");
        let followed = [(String::new(), followed.to_string())].into();
        ReachIndex::new(&events, &l).own_entries_take(&events, &l, &followed)
    }

    // A `NumberSequence` call on a followed sequence behind any one entry point counts, also through the app's own
    // procedures and events; one that only a test method reaches does not.
    #[test]
    fn own_entries_take_when_a_body_behind_an_entry_point_names_a_followed_sequence() {
        let take = "NumberSequence.Next('S');";
        for (name, expected) in [
            ("BehindMicrosoftsInsert(var Rec: Record Customer)", true),
            ("BehindRecordRefInsert(var Rec: Record OwnRow)", true),
            ("OwnEvent()", true),
            ("Direct(RecRef: RecordRef)", true),
            ("BehindCodeunit49()", true),
            ("OnInsert()", true),
            ("OnAfterInsert()", true),
            ("Area()", true),
            ("OnInstallAppPerCompany()", false),
            ("OnUpgradePerCompany()", false),
            ("OnRun()", false),
            ("NoSuchRoutine()", false),
        ] {
            let src = SRC.replacen(&format!("{name} begin end;"), &format!("{name} begin {take} end;"), 1);
            let src =
                format!("{src} codeunit 50110 Tests {{ Subtype = Test; [Test] procedure T() begin {take} end; }}");
            assert_eq!(takes(&src, &[&OWN[..], &["Tests"]].concat(), "s"), expected, "{name}");
        }
        // A procedure behind the OnRun trigger of a codeunit without a Subtype.
        let helper = "procedure Helper() begin OnOwn(); end;";
        assert!(takes(
            &SRC.replacen(helper, &format!("procedure Helper() begin {take} end;"), 1),
            &OWN,
            "S"
        ));
    }

    // A call with a constant name takes that sequence only; a name that is no constant can be each; a call inside one
    // of Microsoft's routines is not counted (runner issue 11142).
    #[test]
    fn own_entries_take_compares_constant_names_and_leaves_out_microsofts_bodies() {
        let direct = "Direct(RecRef: RecordRef) begin end;";
        let with = |body: &str| {
            SRC.replacen(
                direct,
                &format!("Direct(RecRef: RecordRef) var N: Text; D: Codeunit Draws; begin {body} end;"),
                1,
            )
        };
        for (body, followed, expected) in [
            ("NumberSequence.Next('Other');", "S", false),
            ("NumberSequence.Next('Other');", "OTHER", true),
            ("NumberSequence.Next('Other'); NumberSequence.Restart(N);", "S", true),
            (
                "if NumberSequence.Exists(N) then N := Format(NumberSequence.Current(N));",
                "S",
                false,
            ),
            ("D.Draw();", "S", false),
        ] {
            assert_eq!(takes(&with(body), &OWN, followed), expected, "{body} {followed}");
        }
        // The same call in a codeunit of the app itself is counted.
        assert!(takes(&with("D.Draw();"), &[&OWN[..], &["Draws"]].concat(), "S"));
    }
}
