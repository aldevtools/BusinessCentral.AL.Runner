//! The isolated storage slot a call names (al-vm `storage_kind::iso_named`), as a running session counts it
//! (`Session::isolated_calls`): the test run refuses a codeunit after another one only when it named a slot that one left
//! unknown (al-testrun `carry_after.rs`).

use al_sema::workspace::AppSource;
use al_vm::{Engine, IsoScope, Session};

/// The slots that `body` names, run as a procedure with the Text variables `K` and `T`.
fn named(body: &str) -> IsoScope {
    let src = format!("codeunit 50100 C {{ procedure F() var K: Text; T: Text; begin {body} end; }}");
    let (ws, l) = al_sema::lower::compile(
        vec![AppSource {
            id: "a".into(),
            name: "a".into(),
            dependencies: vec![],
            files: vec![("f.al".into(), src)],
        }],
        &Default::default(),
    );
    assert!(ws.diagnostics.is_empty(), "{:?}", ws.diagnostics);
    let oi = l.program.objects.iter().position(|o| o.name == "C").unwrap();
    let ri = l.program.objects[oi]
        .routines
        .iter()
        .position(|r| r.name == "F")
        .unwrap();
    let mut s = Session::new(Engine::new(l.program, vec![]));
    let inst = s.instance(oi);
    s.start_counting_storage_calls();
    s.call(oi, ri, inst, vec![]).unwrap();
    s.isolated_calls().clone()
}

/// The keys of `scope`, and nothing else.
fn keys(scope: &IsoScope) -> Vec<(&str, &str)> {
    match scope {
        IsoScope::Keys(k) => k.iter().map(|(s, k)| (s.as_str(), k.as_str())).collect(),
        IsoScope::Any => panic!("the call counts as any slot"),
    }
}

#[test]
fn delete_and_contains_name_the_key_they_are_given() {
    assert_eq!(
        keys(&named("if IsolatedStorage.Contains('one') then;")),
        [("app0", "one")]
    );
    assert_eq!(
        keys(&named("if IsolatedStorage.Delete('two') then;")),
        [("app0", "two")]
    );
    assert_eq!(
        keys(&named(
            "if IsolatedStorage.Contains('one') then IsolatedStorage.Delete('two');"
        )),
        [("app0", "one")],
        "a call that does not run names nothing"
    );
}

#[test]
fn the_scope_argument_is_part_of_the_slot() {
    let r = named("if IsolatedStorage.Delete('k', DataScope::Module) then; if IsolatedStorage.Get('k', T) then;");
    assert_eq!(keys(&r), [("app0", "k")], "no scope is the Module scope");
    for call in ["Contains", "Delete"] {
        let r = named(&format!("if IsolatedStorage.{call}('k', DataScope::Company) then;"));
        let got = keys(&r);
        assert!(
            got.len() == 1 && got[0].0.starts_with("app0:company:") && got[0].1 == "k",
            "{call}: {got:?}"
        );
    }
}

#[test]
fn a_key_from_a_variable_names_the_value_it_has_when_the_call_runs() {
    let r =
        named("K := 'a'; K += 'b'; if IsolatedStorage.Contains(K) then; K := 'c'; if IsolatedStorage.Delete(K) then;");
    assert_eq!(keys(&r), [("app0", "ab"), ("app0", "c")]);
}

#[test]
fn set_encrypted_counts_as_any_slot() {
    assert_eq!(named("IsolatedStorage.SetEncrypted('k', 'v');"), IsoScope::Any);
}
