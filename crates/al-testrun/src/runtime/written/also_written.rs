//! The tables a reach can change with what the runtime writes itself: a Rename rewrites the rows that relate to the renamed
//! one, the delete of a User row takes its User Property row (al-vm `also_written.rs`). Entry point: `ReachIndex::changed_tables`.
//!
//! Also the one event such a write raises: a Rename in another company raises the after-event of each related row it
//! rewrites (al-vm `events_a_rename_raises`, assumption `rename-raises-related-row-events`), a Rename in the session company
//! none. Which company a record names is not known statically: an earlier codeunit can have left another one in any object
//! that outlives it. So no walk enters those subscribers but [`reach_with_related_rows`], which enters all of them. It is
//! for the questions whose answer only takes a table or store off what a codeunit may have changed (`not_run_link.rs`; for
//! the tables `carry_after/unnamed.rs` makes that hold): entering too many there keeps the wider answer.

use super::{AlsoWritten, BTreeSet, Lowered, ObjKind, ReachFacts, ReachIndex, Rec, Step, Walk, ops};
use al_builtins::record_op::RecordOp;

/// The facts of the joined reach of the routines `roots`, with the subscribers of the related rows that a Rename in it
/// rewrites, whatever company the renamed record names. `database_events`: with the subscribers of the `Global Triggers`
/// database events, as [`super::union_reach_facts_skipping`], else as [`super::union_reach_facts_without_database_events`].
pub(crate) fn reach_with_related_rows(
    events: &al_vm::events::Registry,
    lowered: &Lowered,
    index: &ReachIndex,
    roots: &[(usize, usize)],
    database_events: bool,
) -> ReachFacts {
    let mut walk = Walk::new(events, lowered, index);
    // As if they were pushed already (`Walk::note_table_write`).
    walk.global_triggers = !database_events;
    walk.stack.extend(roots.iter().rev().copied());
    let mut entered = BTreeSet::new();
    while !walk.stack.is_empty() {
        walk.run(&|_| false);
        for also in &walk.out.also_written {
            let AlsoWritten::RelatedTo(t) = *also else { continue };
            if entered.insert(t) {
                let raised = index.raised_by(lowered, t).iter();
                let subscribers =
                    raised.filter_map(|&(child, event)| events.subscribers.get(&(child as usize, event.into())));
                walk.stack.extend(subscribers.flatten().map(|s| (s.object, s.routine)));
            }
        }
    }
    walk.out
}

impl Walk<'_> {
    /// [`Step::Also`]: notes what the runtime writes itself.
    pub(super) fn also(&mut self, a: AlsoWritten) {
        if self.facts {
            self.out.also_written.insert(a);
        }
    }
}

impl ReachIndex {
    /// The tables a Rename of a row of table `t` rewrites.
    fn rewritten_by(&self, lowered: &Lowered, t: u32) -> &BTreeSet<u32> {
        let t = t as usize;
        self.rewritten[t].get_or_init(|| al_vm::tables_a_rename_rewrites(&lowered.program, t))
    }

    /// al-vm `events_a_rename_raises`, asked once per table.
    fn raised_by(&self, lowered: &Lowered, t: u32) -> &BTreeSet<(u32, &'static str)> {
        let t = t as usize;
        self.raised[t].get_or_init(|| al_vm::events_a_rename_raises(&lowered.program, t))
    }

    /// The tables reach `f` can change as far as it names them: those it writes, and those the runtime writes itself along
    /// with it (corpus:"LT TR Arms"/Seed Rename_FollowsOnlyTheArmsThatApply for a Rename). What `f` does not name is
    /// `writes_any` and `unknown`.
    pub(crate) fn changed_tables(&self, lowered: &Lowered, f: &ReachFacts) -> BTreeSet<u32> {
        let mut out = f.writes.clone();
        for also in &f.also_written {
            match *also {
                AlsoWritten::RelatedTo(t) => out.extend(self.rewritten_by(lowered, t)),
                AlsoWritten::Platform(id) => out.extend(self.by_id.get(&(ObjKind::Table, id)).map(|&t| t as u32)),
                AlsoWritten::CompanyData => {
                    let heads = lowered.program.objects.heads().iter().enumerate();
                    out.extend(
                        heads
                            .filter(|(_, o)| o.table.as_ref().is_some_and(|t| t.per_company))
                            .map(|(t, _)| t as u32),
                    );
                }
            }
        }
        out
    }
}

impl Rec<'_> {
    /// What the runtime writes itself along with the row operations `op` (bits of [`ops`]) on stored rows of table `t`.
    pub(super) fn also_written_by_row(&mut self, t: u32, op: u8) {
        let head = &self.lowered.program.objects.heads()[t as usize];
        for (bit, row_op) in [
            (ops::INSERT, RecordOp::Insert),
            (ops::MODIFY, RecordOp::Modify),
            (ops::DELETE, RecordOp::Delete),
            (ops::RENAME, RecordOp::Rename),
        ] {
            if op & bit != 0 {
                for a in al_vm::also_written_by_row(head, t, row_op) {
                    self.step(Step::Also(a));
                }
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::super::reach_facts;
    use super::super::tests::{lowered, routine};
    use super::*;

    const APP: &str = r#"
        table 50100 P { fields { field(1; K; Code[10]) { } } keys { key(PK; K) { } } }
        table 50101 CK { fields { field(1; P; Code[10]) { TableRelation = P; } } keys { key(PK; P) { } } }
        table 50102 CF { fields { field(1; N; Integer) { } field(2; P; Code[10]) { TableRelation = P; } }
            keys { key(PK; N) { } } }
        table 50107 CU { fields { field(1; P; Code[10]) { TableRelation = P; } } keys { key(PK; P) { } } }
        table 50108 G { fields { field(1; P; Code[10]) { TableRelation = KeyAudit; } } keys { key(PK; P) { } } }
        table 50103 KeyAudit { fields { field(1; K; Code[10]) { } } keys { key(PK; K) { } } }
        table 50104 FieldAudit { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
        table 50105 Unraised { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
        table 50106 Second { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
        codeunit 50110 Subs {
            [EventSubscriber(ObjectType::Table, Database::CK, 'OnAfterRenameEvent', '', false, false)]
            local procedure A(var Rec: Record CK) var X: Record KeyAudit; begin X.Rename('N'); end;
            [EventSubscriber(ObjectType::Table, Database::CF, 'OnAfterModifyEvent', '', false, false)]
            local procedure B(var Rec: Record CF) var X: Record FieldAudit; begin X.Insert(); end;
            [EventSubscriber(ObjectType::Table, Database::CU, 'OnAfterModifyEvent', '', false, false)]
            local procedure C(var Rec: Record CU) var X: Record Unraised; begin X.Insert(); end;
            [EventSubscriber(ObjectType::Table, Database::G, 'OnAfterRenameEvent', '', false, false)]
            local procedure D(var Rec: Record G) var X: Record Second; begin X.Insert(); end; }
        codeunit 50113 X {
            procedure Renames() var R: Record P; begin R.Rename('N'); end;
            procedure Modifies() var R: Record P; begin R.Modify(); end; }
    "#;
    const RECORD_LINK: &str = r#"table 2000000068 "Record Link" { fields { field(1; "Link ID"; Integer) { } } keys { key(PK; "Link ID") { } } }"#;

    /// The runtime raises a related row's event only in a program that holds the Record Link table (al-vm
    /// `Session::renames_in_another_company`), and only the event of the write it makes: a rename for a relation field in
    /// the key, a modify for any other. A Rename in a subscriber is followed too. Every other walk enters none.
    #[test]
    fn a_rename_enters_the_related_rows_subscribers_whose_event_can_be_raised() {
        for (with_links, src) in [(true, format!("{APP}\n{RECORD_LINK}")), (false, APP.to_string())] {
            let l = lowered(&src);
            let events = al_vm::events::Registry::build(&l.program);
            let index = ReachIndex::new(&events, &l);
            let written = |f: &ReachFacts| -> Vec<&str> {
                let heads = l.program.objects.heads();
                (f.writes.iter()).map(|&t| heads[t as usize].name.as_str()).collect()
            };
            for (name, raises) in [("Renames", true), ("Modifies", false)] {
                let (o, r) = routine(&l, "X", name);
                assert_eq!(written(&reach_facts(&events, &l, &index, o, r)), ["P"], "{name}");
                let expected: &[&str] = match raises && with_links {
                    true => &["P", "KeyAudit", "FieldAudit", "Second"],
                    false => &["P"],
                };
                for database_events in [false, true] {
                    let f = reach_with_related_rows(&events, &l, &index, &[(o, r)], database_events);
                    assert_eq!(written(&f), expected, "{name}, Record Link {with_links}");
                }
            }
        }
    }

    /// The walk of the database event subscribers (`login.rs` asks it around every test) enters no related row's
    /// subscriber for a Rename one of them makes: what such a subscriber does would refuse a test codeunit.
    #[test]
    fn a_rename_of_a_database_event_subscriber_enters_no_related_rows_subscribers() {
        let log = r#"codeunit 50114 Log {
            [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'OnDatabaseInsert', '', false, false)]
            local procedure OnInsert(RecRef: RecordRef) var R: Record P; begin R.Rename('N'); end; }"#;
        let l = lowered(&format!("{APP}\n{RECORD_LINK}\n{log}"));
        let events = al_vm::events::Registry::build(&l.program);
        let index = ReachIndex::new(&events, &l);
        let f = super::super::global_triggers_reach_facts(&events, &l, &index, &[]);
        let heads = l.program.objects.heads();
        let written: Vec<&str> = f.writes.iter().map(|&t| heads[t as usize].name.as_str()).collect();
        assert_eq!(written, ["P"]);
    }
}
