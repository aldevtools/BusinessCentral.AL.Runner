//! When the request page's OnInit of a report rests on assumption `report-page-on-init-place`: only where the place it runs at
//! (`Session::request_page_on_init`) can show in the result. Pinned is the place for a procedure as the first use and for a run
//! (corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_ProcedureThenRunWithoutPage,
//! corpus:"LT Y2 RP OnInit First Use"/RequestPage_OnInit_NoProcedureRunWithoutPage).

use std::cell::RefCell;
use std::collections::{BTreeSet, HashSet};
use std::rc::{Rc, Weak};

use al_builtins::assumptions::{Assumption, assume};
use al_ir::{Expr, Place};

use super::{Inst, Session};
use crate::Engine;
use crate::named_places::stmts_name;

/// What used the report instance first.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(crate) enum FirstUse {
    /// A procedure of the report, or a method of a report with a SaveValues page: the pinned place.
    Procedure,
    /// A run of the report.
    Run,
    /// A method that does not run the report: SetTableView, UseRequestPage, ObjectId.
    Method,
}

/// What the code of an OnInit can do, with the procedures and the subscribers it reaches.
#[derive(Clone, Default, Debug, PartialEq, Eq)]
pub(crate) struct OnInitBody {
    /// It does more than read and set the report's own variables: a write, a Commit, a dialog, an error, an event with a
    /// subscriber, a variable of a SingleInstance codeunit, or code the walk of `effects.rs` cannot read.
    lasting: bool,
    /// It names CurrReport or the record of a data item.
    report: bool,
    /// It reads a table.
    tables: bool,
    /// The report's own variables it names.
    own: BTreeSet<usize>,
}

/// An OnInit that ran at a method, until the report runs.
#[derive(Debug)]
pub(crate) struct EarlyOnInit {
    pub(crate) inst: Weak<RefCell<al_builtins::value::Instance>>,
    body: OnInitBody,
    /// `MemStore::mutations` at the OnInit.
    mutations: u64,
}

/// Whether the OnInit `body` rests on the assumption where it runs. `quit`: OnInitReport quit the report before it.
fn rests(first: FirstUse, quit: bool, body: &OnInitBody) -> bool {
    quit || match first {
        FirstUse::Procedure => false,
        FirstUse::Run => body.report,
        FirstUse::Method => body.report || body.lasting,
    }
}

/// Whether what happened between the method and the run makes the place show: something `wrote` a table, or a procedure of the
/// report `named` one of its variables.
fn rests_later(body: &OnInitBody, wrote: bool, named: &BTreeSet<usize>) -> bool {
    body.tables && wrote || !body.own.is_disjoint(named)
}

/// The Record methods that read rows, of those `effects.rs` counts as plain.
const READS_TABLE: [&str; 12] = [
    "CalcFields",
    "CalcSums",
    "Count",
    "CountApprox",
    "Find",
    "FindFirst",
    "FindLast",
    "FindSet",
    "Get",
    "GetBySystemId",
    "IsEmpty",
    "Next",
];

impl Engine {
    /// The facts of OnInit `routine` of report `object`, worked out once.
    fn on_init_body(&self, object: usize, routine: usize) -> OnInitBody {
        let at = (object, routine);
        if let Some(known) = self.on_init_bodies.lock().expect("OnInit bodies lock").get(&at) {
            return known.clone();
        }
        let walked = self.walk_reading_collections(object, routine);
        let mut body = self.names_of(object, routine);
        body.lasting |= walked.effect().is_some() || walked.checked_write().is_some() || walked.dialog().is_some();
        let mut bodies = self.on_init_bodies.lock().expect("OnInit bodies lock");
        bodies.insert(at, body.clone());
        body
    }

    /// What the code `routine` of `object` reaches names. A variable of the extended report counts as the report's own.
    fn names_of(&self, object: usize, routine: usize) -> OnInitBody {
        let found = RefCell::new(OnInitBody::default());
        let items = self.program.objects[object].report.iter().flat_map(|r| &r.items);
        let items: HashSet<usize> = items.filter_map(|i| i.slot).collect();
        let mut seen = HashSet::from([(object, routine)]);
        let mut todo = vec![(object, routine)];
        while let Some((o, r)) = todo.pop() {
            let Some(code) = self.program.objects.get(o).and_then(|x| x.routines.get(r)) else {
                continue;
            };
            let single = self.object_facts[o].single_instance;
            stmts_name(code.body.stmts(), &|p| {
                let mut found = found.borrow_mut();
                match p {
                    Place::Global(n) if o == object => {
                        found.own.insert(*n);
                        found.report |= items.contains(n);
                    }
                    Place::Global(_) => found.lasting |= single,
                    Place::BaseGlobal(n) => {
                        found.own.insert(*n);
                    }
                    _ => {}
                }
                false
            });
            let mut next = Vec::new();
            al_ir::types::for_each_expr_post(code.body.stmts(), &mut |e| match e {
                Expr::Call { object, routine, .. } => next.push((*object, *routine)),
                Expr::Builtin { id, receiver, .. } => {
                    let id = id.written_base();
                    let class = id.name().split_once('.').map_or("", |(class, _)| class);
                    let mut found = found.borrow_mut();
                    found.report |= class == "Report" && receiver.is_none();
                    found.tables |= class == "Record" && READS_TABLE.contains(&id.method());
                }
                _ => {}
            });
            let publisher = self.events.publishers.get(&(o, r));
            let subscribers = publisher.and_then(|p| self.events.subscribers_at(p.object, &p.event));
            for s in subscribers.into_iter().flatten() {
                found.borrow_mut().lasting = true;
                next.push((s.object, s.routine));
            }
            todo.extend(next.into_iter().filter(|n| seen.insert(*n)));
        }
        found.into_inner()
    }
}

impl Session {
    /// The gate before the OnInit `routine` of `inst` runs.
    pub(super) fn page_on_init_place(&mut self, inst: &Inst, routine: usize, first: FirstUse, quit: bool) {
        let object = inst.borrow().object as usize;
        let body = self.engine.on_init_body(object, routine);
        if rests(first, quit, &body) {
            assume(Assumption::ReportPageOnInitPlace);
        } else if first == FirstUse::Method {
            // A body that rests on nothing here writes no table, so the count stands for after it too.
            self.report.early_on_init.push(EarlyOnInit {
                inst: Rc::downgrade(inst),
                body,
                mutations: self.store.mutations(),
            });
        }
    }

    /// Code `routine` of `object` starts on `inst`, the report or an extension of it, before the report ran.
    pub(crate) fn early_on_init_named(&mut self, inst: &Inst, object: usize, routine: usize) {
        let of = inst.borrow().base.as_ref().map_or(Rc::as_ptr(inst), Weak::as_ptr);
        let early = &mut self.report.early_on_init;
        let Some(at) = early.iter().position(|e| e.inst.as_ptr() == of) else {
            return;
        };
        if rests_later(&early[at].body, false, &self.engine.names_of(object, routine).own) {
            early.swap_remove(at);
            assume(Assumption::ReportPageOnInitPlace);
        }
    }

    /// The report `inst` runs, or a handler takes the run: here its OnInit ran before.
    pub(crate) fn early_on_init_ends(&mut self, inst: &Inst) {
        let of = Rc::as_ptr(inst);
        let early = &mut self.report.early_on_init;
        if let Some(at) = early.iter().position(|e| e.inst.as_ptr() == of) {
            let e = early.swap_remove(at);
            if rests_later(&e.body, e.mutations != self.store.mutations(), &BTreeSet::new()) {
                assume(Assumption::ReportPageOnInitPlace);
            }
        }
    }

    /// The variable of `inst` got it as a new instance after an error: its first use rests on the assumption.
    pub(crate) fn renewed_by_error(&mut self, inst: &Inst) {
        self.report.renewed_by_error.retain(|w| w.strong_count() > 0);
        self.report.renewed_by_error.push(Rc::downgrade(inst));
    }

    /// First use of `inst`: what the marks say of it ends here.
    pub(super) fn on_init_marks_end(&mut self, inst: &Inst) {
        let of = Rc::as_ptr(inst);
        self.report
            .early_on_init
            .retain(|e| e.inst.strong_count() > 0 && e.inst.as_ptr() != of);
        let renewed = &mut self.report.renewed_by_error;
        if let Some(at) = renewed.iter().position(|w| w.as_ptr() == of) {
            renewed.swap_remove(at);
            assume(Assumption::ReportPageOnInitPlace);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn body(set: impl Fn(&mut OnInitBody)) -> OnInitBody {
        let mut body = OnInitBody {
            own: BTreeSet::from([1, 2]),
            ..OnInitBody::default()
        };
        set(&mut body);
        body
    }

    #[test]
    fn a_body_that_reads_and_sets_own_variables_is_clean_at_every_first_use() {
        let reads = body(|b| b.tables = true);
        for first in [FirstUse::Procedure, FirstUse::Run, FirstUse::Method] {
            assert!(!rests(first, false, &reads), "{first:?}");
        }
        assert!(!rests_later(&reads, false, &BTreeSet::from([3])));
    }

    #[test]
    fn a_lasting_effect_rests_only_where_a_method_is_the_first_use() {
        let writes = body(|b| b.lasting = true);
        assert!(rests(FirstUse::Method, false, &writes));
        assert!(!rests(FirstUse::Run, false, &writes));
        assert!(!rests(FirstUse::Procedure, false, &writes));
    }

    #[test]
    fn a_body_that_names_the_report_rests_at_a_method_and_at_a_run() {
        let names = body(|b| b.report = true);
        assert!(rests(FirstUse::Method, false, &names));
        assert!(rests(FirstUse::Run, false, &names));
        assert!(!rests(FirstUse::Procedure, false, &names));
    }

    #[test]
    fn an_on_init_after_a_quit_always_rests() {
        for first in [FirstUse::Procedure, FirstUse::Run, FirstUse::Method] {
            assert!(rests(first, true, &OnInitBody::default()), "{first:?}");
        }
    }

    #[test]
    fn a_write_before_the_run_rests_where_the_body_reads_a_table() {
        assert!(rests_later(&body(|b| b.tables = true), true, &BTreeSet::new()));
        assert!(!rests_later(&body(|_| ()), true, &BTreeSet::new()));
    }

    #[test]
    fn a_procedure_before_the_run_rests_where_it_names_a_variable_of_the_body() {
        assert!(rests_later(&body(|_| ()), false, &BTreeSet::from([2])));
        assert!(!rests_later(&body(|_| ()), false, &BTreeSet::from([3])));
    }
}
