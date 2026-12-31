//! The tables a reach can change with what the runtime writes itself: a Rename rewrites the rows that relate to the renamed
//! one, the delete of a User row takes its User Property row (al-vm `also_written.rs`). Entry point: `ReachIndex::changed_tables`.
//!
//! Also the one event such a write raises: a Rename in another company raises the after-event of each related row it
//! rewrites (al-vm `events_a_rename_raises`, assumption `rename-raises-related-row-events`), a Rename in the session company
//! none. Entry point: `Walk::next_routine`, which enters those subscribers for a table whose records can name another
//! company ([`Companies`]).

use super::{
    AlsoWritten, Arg, BTreeSet, Const, Expr, Lowered, ObjKind, ReachFacts, ReachIndex, Rec, RtType, Step, Walk, ops,
};
use crate::runtime::discovery::single_instance;
use al_builtins::library_kind::LibraryKind;
use al_builtins::record_op::RecordOp;

/// The tables whose records can name another company than the session's.
#[derive(Default)]
pub(super) struct OtherCompany {
    tables: BTreeSet<u32>,
    /// A record of any table: the table is not known.
    any: bool,
}

impl OtherCompany {
    pub(super) fn note(&mut self, table: Option<u32>) {
        match table {
            Some(t) => {
                self.tables.insert(t);
            }
            None => self.any = true,
        }
    }

    fn holds(&self, t: u32) -> bool {
        self.any || self.tables.contains(&t)
    }
}

/// What a walk knows of the companies its records name.
#[derive(Default)]
pub(super) struct Companies {
    /// What the reach itself makes name another company.
    pub(super) named: OtherCompany,
    /// The renamed tables whose related rows' subscribers are entered.
    entered: BTreeSet<u32>,
    /// The codeunits the walk starts in: their variables keep what an earlier test left. `None` before the first step.
    started_in: Option<BTreeSet<usize>>,
    /// This walk answers [`Walk::left_naming`]: it asks no other codeunit's.
    asked_for_codeunit: bool,
}

/// The tables of the records a slot of type `ty` can hold: one, any (`Some(None)`), or no record at all (`None`).
fn records_of(ty: &RtType) -> Option<Option<u32>> {
    match crate::impact_static::element_type(ty) {
        RtType::Record(t, _) => Some(Some(*t)),
        RtType::Variant | RtType::Page(_) | RtType::Library(LibraryKind::RecordRef) => Some(None),
        _ => None,
    }
}

impl Walk<'_> {
    /// [`Step::Also`]: notes what the runtime writes itself.
    pub(super) fn also(&mut self, a: AlsoWritten) {
        if self.facts {
            self.out.also_written.insert(a);
        }
    }

    /// The next routine to visit. Once the others are done, the subscribers a Rename in another company runs: whether a
    /// record can name one is known only then.
    pub(super) fn next_routine(&mut self) -> Option<(usize, usize)> {
        if self.companies.started_in.is_none() {
            let heads = self.lowered.program.objects.heads();
            let codeunit = |o: &usize| heads.get(*o).is_some_and(|h| h.kind == ObjKind::Codeunit);
            self.companies.started_in = Some(self.stack.iter().map(|&(o, _)| o).filter(codeunit).collect());
        }
        if self.stack.is_empty() && !self.calls_only {
            self.related_row_subscribers();
        }
        self.stack.pop()
    }

    fn related_row_subscribers(&mut self) {
        let (lowered, events) = (self.lowered, self.events);
        let renamed: Vec<u32> = (self.out.also_written.iter())
            .filter_map(|a| match a {
                AlsoWritten::RelatedTo(t) if !self.companies.entered.contains(t) => Some(*t),
                _ => None,
            })
            .collect();
        for t in renamed {
            let listened: Vec<_> = (self.index.raised_by(lowered, t).iter())
                .filter_map(|&(child, event)| Some((child, events.subscribers.get(&(child as usize, event.into()))?)))
                .collect();
            if listened.is_empty() || !self.can_name_other_company(t) {
                continue;
            }
            self.companies.entered.insert(t);
            for (child, subs) in listened {
                // The subscriber gets the related row as a record of that company.
                self.companies.named.note(Some(child));
                self.stack.extend(subs.iter().map(|s| (s.object, s.routine)));
            }
        }
    }

    /// Whether a record of table `t` in this reach can name another company: the reach makes one do so, or it names a
    /// variable that outlives it (of a codeunit it starts in, or of a SingleInstance one) and that codeunit's code can
    /// have left one there.
    fn can_name_other_company(&self, t: u32) -> bool {
        if self.companies.named.holds(t) {
            return true;
        }
        if self.companies.asked_for_codeunit {
            return false;
        }
        let objects = &self.lowered.program.objects;
        let started_in = || self.companies.started_in.iter().flatten();
        (self.out.globals_read.iter().chain(&self.out.globals_written))
            .filter(|&&(o, slot)| {
                let of = objects[o].globals.get(slot).and_then(|g| records_of(&g.ty));
                of.is_some_and(|table| table.is_none_or(|table| table == t))
            })
            .any(|&(o, _)| match single_instance(&objects[o]) {
                true => self.left_naming(o).holds(t),
                // An instance the codeunits the walk starts in can keep.
                false => started_in().any(|&o| self.left_naming(o).holds(t)),
            })
    }

    /// The tables whose records the code of codeunit `o` can leave naming another company, whichever of its routines ran.
    fn left_naming(&self, o: usize) -> &OtherCompany {
        self.index.left_naming[o].get_or_init(|| {
            let obj = &self.lowered.program.objects[o];
            let mut walk = Walk::new(self.events, self.lowered, self.index);
            walk.companies.asked_for_codeunit = true;
            walk.stack.extend((0..obj.routines.len()).map(|r| (o, r)));
            // Any code can call a SingleInstance codeunit, with a record this walk does not see.
            if single_instance(obj) {
                for rt in obj.routines.iter().filter(|rt| !rt.local) {
                    for of in rt.locals.iter().take(rt.params).filter_map(|p| records_of(&p.ty)) {
                        walk.companies.named.note(of);
                    }
                }
            }
            walk.run(&|_| false);
            walk.companies.named.any |= walk.out.unknown.is_some();
            walk.companies.named
        })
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
    /// Notes a call that can make a record name another company: `ChangeCompany` of a Record of table `table` or of a
    /// RecordRef, and `RecordRef.Open` with a company. No name and an empty one are the session's company
    /// (al-vm `Session::change_company`).
    pub(super) fn names_other_company(&mut self, (kind, method): (&str, &str), table: Option<u32>, args: &[Arg]) {
        let company = match (kind, method) {
            ("Record" | "RecordRef", "ChangeCompany") => args.first(),
            ("RecordRef", "Open") => args.get(2),
            _ => None,
        };
        match company {
            None => {}
            Some(Arg::Value(Expr::Const(Const::Text(name)))) if name.as_str().is_empty() => {}
            Some(_) => self.step(Step::OtherCompany(table)),
        }
    }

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
        table 50103 KeyAudit { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
        table 50104 FieldAudit { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
        table 50105 Unraised { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
        table 50106 U { fields { field(1; K; Integer) { } } keys { key(PK; K) { } } }
        codeunit 50110 Subs {
            [EventSubscriber(ObjectType::Table, Database::CK, 'OnAfterRenameEvent', '', false, false)]
            local procedure A(var Rec: Record CK) var X: Record KeyAudit; begin X.Insert(); end;
            [EventSubscriber(ObjectType::Table, Database::CF, 'OnAfterModifyEvent', '', false, false)]
            local procedure B(var Rec: Record CF) var X: Record FieldAudit; begin X.Insert(); end;
            [EventSubscriber(ObjectType::Table, Database::CU, 'OnAfterModifyEvent', '', false, false)]
            local procedure C(var Rec: Record CU) var X: Record Unraised; begin X.Insert(); end; }
        codeunit 50111 Keeper { SingleInstance = true; var G: Record P;
            procedure Keep(var R: Record P) begin G := R; end;
            procedure Renames() begin G.Rename('N'); end; }
        codeunit 50112 Closed { SingleInstance = true; var G: Record P;
            procedure Renames() begin G.Rename('N'); end; }
        codeunit 50113 X {
            procedure Session() var R: Record P; begin R.Rename('N'); end;
            procedure OtherTable() var R: Record P; T: Record U; begin T.ChangeCompany('O'); R.Rename('N'); end;
            procedure EmptyName() var R: Record P; begin R.ChangeCompany(''); R.Rename('N'); end;
            procedure Changed() var R: Record P; begin R.Rename('N'); R.ChangeCompany('O'); end;
            procedure Opened() var R: Record P; F: RecordRef;
                begin F.Open(50100, false, 'O'); F.SetTable(R); R.Rename('N'); end;
            procedure Single() var S: Codeunit Keeper; begin S.Renames(); end;
            procedure SingleClosed() var S: Codeunit Closed; begin S.Renames(); end;
            }
        codeunit 50114 Y { var G: Record P;
            procedure Names() begin G.ChangeCompany('O'); end;
            procedure Global() begin G.Rename('N'); end;
            procedure Local() var R: Record P; begin R.Rename('N'); end; }
    "#;
    const RECORD_LINK: &str = r#"table 2000000068 "Record Link" { fields { field(1; "Link ID"; Integer) { } } keys { key(PK; "Link ID") { } } }"#;

    /// The runtime raises a related row's event only for a Rename in another company, in a program that holds the Record
    /// Link table (al-vm `Session::renames_in_another_company`), and only the event of the write it makes: a rename for a
    /// relation field in the key, a modify for any other.
    #[test]
    fn a_rename_enters_the_related_rows_subscribers_only_where_their_event_can_be_raised() {
        for (with_links, src) in [(true, format!("{APP}\n{RECORD_LINK}")), (false, APP.to_string())] {
            let l = lowered(&src);
            let events = al_vm::events::Registry::build(&l.program);
            let index = ReachIndex::new(&events, &l);
            for (object, name, raises) in [
                ("X", "Session", false),
                ("X", "OtherTable", false),
                ("X", "EmptyName", false),
                ("X", "Changed", true),
                ("X", "Opened", true),
                ("X", "Single", true),
                ("X", "SingleClosed", false),
                ("Y", "Global", true),
                ("Y", "Local", false),
            ] {
                let (o, r) = routine(&l, object, name);
                let f = reach_facts(&events, &l, &index, o, r);
                let audits: Vec<&str> = (f.writes.iter())
                    .map(|&t| l.program.objects.heads()[t as usize].name.as_str())
                    .filter(|n| *n != "P")
                    .collect();
                let expected: &[&str] = if raises && with_links {
                    &["KeyAudit", "FieldAudit"]
                } else {
                    &[]
                };
                assert_eq!(audits, expected, "{object}.{name}, Record Link {with_links}");
            }
        }
    }
}
