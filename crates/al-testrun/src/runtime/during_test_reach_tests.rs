//! The bare-id subscribers served during a `[Test]` method only (al-vm `events/during_test.rs`) are in the reach of a
//! test and in no other walk.

use al_sema::AppSource;
use al_vm::Engine;

use super::subscribers_reached_from;
use crate::runtime::written::{ReachIndex, reach_facts, test_reach_facts};

#[test]
fn only_the_walk_of_a_test_reaches_a_subscriber_served_during_a_test() {
    let app = |id: &str, deps: &[&str], src: &str| AppSource {
        id: id.into(),
        name: id.into(),
        dependencies: deps.iter().map(|d| d.to_string()).collect(),
        files: vec![(format!("{id}.al"), src.into())],
    };
    let base = al_ir::BASE_APPLICATION_APP_ID;
    let test = r#"
table 50271 "BI Ping Row" { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }
codeunit 50272 "BI Install"
{
    Subtype = Install;
    trigger OnInstallAppPerCompany() var P: Codeunit "BI Base Pub"; begin P.Raise(); end;
}
codeunit 50273 "BI Ping Sub"
{
    [EventSubscriber(ObjectType::Codeunit, 50270, 'OnPing', '', false, false)]
    local procedure OnPing()
    var R: Record "BI Ping Row";
    begin
        R.Id := 9;
        R.Insert();
    end;
}
"#;
    let lib = r#"
codeunit 50270 "BI Base Pub"
{
    procedure Raise() begin OnPing(); end;
    [IntegrationEvent(false, false)]
    local procedure OnPing() begin end;
}
"#;
    let (ws, mut lowered) = al_sema::lower::compile(
        vec![app("test", &[base], test), app(base, &[], lib)],
        &Default::default(),
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    // The shape is served for a codeunit of Microsoft's Base Application, a dependency.
    let publisher = &mut std::sync::Arc::make_mut(&mut lowered.program).apps[1];
    (publisher.publisher, publisher.dependency) = ("Microsoft".into(), true);
    let engine = Engine::new(lowered.program.clone(), Vec::new());
    let object = |name: &str| {
        let objects = &lowered.program.objects;
        objects.iter().position(|o| o.name == name).expect("the object")
    };
    let (install, subscriber) = (object("BI Install"), object("BI Ping Sub"));
    let table = object("BI Ping Row") as u32;
    let index = ReachIndex::new(&engine.events, &lowered);

    let outside = reach_facts(&engine.events, &lowered, &index, install, 0);
    assert!(!outside.writes.contains(&table), "{:?}", outside.writes);
    let reached = subscribers_reached_from(&engine, &lowered, &[(install, 0)]);
    assert!(!reached.contains(&(subscriber, 0)), "{reached:?}");

    let in_a_test = test_reach_facts(&engine.events, &lowered, &index, install, 0);
    assert!(in_a_test.writes.contains(&table), "{:?}", in_a_test.writes);
}
