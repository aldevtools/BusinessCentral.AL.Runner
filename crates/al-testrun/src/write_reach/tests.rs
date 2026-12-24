//! The write reach of many roots is one walk: each body once, and the RecordRef rule still per root.
use super::*;
use crate::runtime::written::tests::{lowered, routine};
use al_vm::Engine;
use std::cell::Cell;

thread_local! {
    /// The bodies walked on this thread ([`Bodies::of`]).
    pub(crate) static BODY_WALKS: Cell<usize> = const { Cell::new(0) };
}

fn names(l: &Lowered, tables: &BTreeSet<u32>) -> Vec<String> {
    let heads = l.program.objects.heads();
    tables.iter().map(|&t| heads[t as usize].name.to_string()).collect()
}

const TABLES: &str = "
    table 50300 TA { fields { field(1; Code; Code[20]) { } } }
    table 50301 TB { fields { field(1; Code; Code[20]) { } } }
    table 50302 TC { fields { field(1; Code; Code[20]) { } } }";

/// Install code that raises one event with `subscribers` subscribers, which all call the same chain of `STEPS` procedures.
fn many_subscribers(subscribers: usize) -> String {
    let subs: String = (0..subscribers)
        .map(|n| {
            format!(
                "[EventSubscriber(ObjectType::Codeunit, Codeunit::Pub, 'OnStep', '', false, false)]
                 local procedure Sub{n}() var C: Codeunit Chain; begin C.Step0(); end; "
            )
        })
        .collect();
    let steps: String = (0..STEPS)
        .map(|n| match n + 1 {
            STEPS => format!("procedure Step{n}() var R: Record TA; begin R.Insert(); end; "),
            next => format!("procedure Step{n}() begin Step{next}(); end; "),
        })
        .collect();
    format!(
        "{TABLES}
        codeunit 50303 Pub {{ procedure Start() begin OnStep(); end;
            [IntegrationEvent(false, false)] local procedure OnStep() begin end; }}
        codeunit 50304 Subs {{ {subs} }}
        codeunit 50305 Chain {{ {steps} }}"
    )
}

const STEPS: usize = 20;

/// Al-runner issue 8758: the install code of a suite with a login subscriber reaches the subscribers of the Base Application,
/// and each of them walked the shared code again, twice. Every body of the reach is walked once, however many
/// subscribers call it.
#[test]
fn the_tables_of_install_code_that_could_not_run_walk_each_body_once() {
    let walks = |subscribers: usize| {
        let l = lowered(&many_subscribers(subscribers));
        let engine = Engine::new(l.program.clone(), Vec::new());
        BODY_WALKS.with(|n| n.set(0));
        let skipped = crate::install::skipped_at_home(&engine, &l, routine(&l, "Pub", "Start"), "why".to_string());
        assert_eq!(names(&l, &skipped.tables), ["TA"]);
        assert!(skipped.assumed.is_empty());
        BODY_WALKS.with(Cell::get)
    };
    let start_and_event = 2;
    assert_eq!(walks(4), start_and_event + 4 + STEPS);
    assert_eq!(walks(40), start_and_event + 40 + STEPS);
}

/// A `RecordRef` write goes to the tables the same root opens: one root's opened table is not written by another root's
/// `RecordRef`, and a parameter comes from outside only when its routine is itself a root.
#[test]
fn a_recordref_write_belongs_to_the_tables_its_own_root_opens() {
    let l = lowered(&format!(
        "{TABLES}
        codeunit 50303 C {{
            procedure OnlyOpensA() var R: RecordRef; begin R.Open(50300); end;
            procedure WritesB() var R: RecordRef; begin R.Open(50301); R.Insert(); end;
            procedure WritesItsParameter(var R: RecordRef) begin R.Insert(); end;
            procedure HandsOverC() var R: RecordRef; begin R.Open(50302); WritesItsParameter(R); end;
            procedure CallsOnlyOpensA() begin OnlyOpensA(); end; }}"
    ));
    let tables = |roots: &[&str]| {
        let bodies = Bodies::default();
        let of = |roots: &[Routine]| tables_changed_or_loaded(&l, &bodies, roots.iter().copied());
        let roots: Vec<Routine> = roots.iter().map(|name| routine(&l, "C", name)).collect();
        let each: BTreeSet<u32> = roots.iter().flat_map(|&root| of(&[root])).collect();
        let together = of(&roots);
        assert_eq!(together, each, "{roots:?}");
        names(&l, &together)
    };
    assert!(tables(&["OnlyOpensA"]).is_empty());
    assert_eq!(tables(&["OnlyOpensA", "WritesB"]), ["TB"]);
    assert_eq!(tables(&["CallsOnlyOpensA", "HandsOverC"]), ["TC"]);
    assert_eq!(tables(&["HandsOverC", "WritesB"]), ["TB", "TC"]);
    assert_eq!(tables(&["HandsOverC", "WritesItsParameter"]), ["TA", "TB", "TC"]);
}
