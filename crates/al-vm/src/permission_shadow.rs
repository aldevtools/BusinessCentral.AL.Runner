//! ADR-062 stage 4, the shadow run: with the process switch on (`al_builtins::permission_shadow::enable`, `al-test-cli
//! --permission-shadow FILE`), a test that does not disable TestPermissions runs with the permission sets the test runner
//! assigns composed as a restricted session, every check is evaluated, and every denial or refusal is noted and turned into a grant.
//! The test therefore runs as it does without the switch; the notes say what stage 4 would change.
//!
//! The wrappers here carry the names of the gates in `permissions.rs`, whose own bodies end in `_decided`.

use crate::Session;
use crate::permissions::Levels;
use al_builtins::assumptions::{Assumption, add_hit_bits, assume, take_hit_bits};
use al_builtins::native::Signal;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{Instance, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// What `decide` answers. When the session is in a shadow run (`active`), the answer is turned into a grant, so the assumptions the
/// decision marked are taken back: the test does not rest on them. The load of a table that the decision reads first marks for
/// the test, which then reads the same rows.
pub(crate) fn apart<T>(active: bool, decide: impl FnOnce() -> T) -> T {
    if !active {
        return decide();
    }
    let before = take_hit_bits();
    let answer = decide();
    let loaded = take_hit_bits().has(Assumption::PackageAutoIncrementFromOne);
    add_hit_bits(before);
    if loaded {
        assume(Assumption::PackageAutoIncrementFromOne);
    }
    answer
}

impl Session {
    /// The test runner's step assigned `role` through the mock: remembered for the shadow run and for the one Insert the
    /// runner's sets deny (`permission_probed/runner_sets_insert.rs`); otherwise the sets are not enforced.
    pub(crate) fn shadow_add_role(&mut self, role: &str) {
        let role: String = role.to_uppercase().chars().take(20).collect();
        if !self.shadow_roles.contains(&role) {
            self.shadow_roles.push(role);
        }
    }

    /// After the runner's steps: the session holds the runner's sets for the shadow run, when the switch is on and they restrict.
    pub(crate) fn shadow_begin(&mut self) {
        if !al_builtins::permission_shadow::enabled()
            || self.shadow_roles.is_empty()
            || !self.runner_permission_sets
            || self.permissions_off
            || self.ignore_permission_mock
        {
            return;
        }
        let mut eff = crate::permissions::SetModel::of(&self.engine).compose(&self.shadow_roles);
        // A set that is not composed in full (a name two tables share, a grant not read) leaves a lower bound of the sets. The shadow
        // run evaluates it as it is, so that denials show at all, and marks every line (`lower bound`): a "would deny" may be a grant
        // the missing part gives.
        self.shadow_lower_bound = eff.as_ref().is_some_and(|e| !e.complete);
        if let Some(e) = &eff {
            if !e.complete {
                eff = Some(std::sync::Arc::new(crate::permissions::EffectivePermissions {
                    complete: true,
                    ..(**e).clone()
                }));
            }
        }
        self.shadow_active = eff.is_some();
        al_builtins::value::set_born_restricted(eff.is_some());
        self.permissions = eff;
    }

    /// The roles of the runner's step that are not enforced: forgotten on every `Clear`.
    pub(crate) fn shadow_clear(&mut self) {
        self.shadow_roles.clear();
        self.shadow_active = false;
        self.shadow_lower_bound = false;
    }

    /// Notes one line for the test that is running: `kind` is `would deny` or `unknown`.
    pub(crate) fn shadow_note(&self, kind: &str, site: &str, detail: &str) {
        let bound = if self.shadow_lower_bound { "\tlower bound" } else { "" };
        al_builtins::permission_shadow::record(format!(
            "{kind}\t{site}\t{detail}\tsets={}{bound}",
            self.shadow_roles.join("+")
        ));
    }

    fn shadow_signal(&self, site: &str, e: &Signal) {
        match e {
            Signal::Error(e) => self.shadow_note("would deny", site, &format!("{} [{}]", e.message, e.code)),
            Signal::Unsupported(why) => self.shadow_note("unknown", site, why),
            other => self.shadow_note("unknown", site, &format!("{other:?}")),
        }
    }

    fn shadow_unit(&self, site: &str, r: Result<(), Signal>) -> Result<(), Signal> {
        match r {
            Err(e) if self.shadow_active => {
                self.shadow_signal(site, &e);
                Ok(())
            }
            r => r,
        }
    }

    pub(crate) fn permission_gate_record(
        &mut self,
        method: RecordOp,
        rec: &crate::records::Rec,
        args: &[Value],
        caller: crate::permission_bulk_no_match::RecordCaller,
    ) -> Result<(), Signal> {
        let r = apart(self.shadow_active, || {
            self.permission_gate_record_decided(method, rec, args, caller)
        });
        self.shadow_unit("record", r)
    }

    pub(crate) fn permission_gate_flowfield(
        &mut self,
        rec: &crate::records::Rec,
        table: usize,
        stack: &[crate::flowfields::CalcFrame],
    ) -> Result<(), Signal> {
        let r = apart(self.shadow_active, || {
            self.permission_gate_flowfield_decided(rec, table, stack)
        });
        self.shadow_unit("flowfield", r)
    }

    pub(crate) fn permission_gate_object_read(&mut self, object: usize, tables: &[usize]) -> Result<(), Signal> {
        let r = apart(self.shadow_active, || {
            self.permission_gate_object_read_decided(object, tables)
        });
        self.shadow_unit("object read", r)
    }

    pub(crate) fn permission_gate_execute(&mut self, object: usize) -> Result<(), Signal> {
        let r = apart(self.shadow_active, || self.permission_gate_execute_decided(object));
        self.shadow_unit("execute", r)
    }

    pub(crate) fn permission_gate_call(
        &mut self,
        object: usize,
        routine: usize,
        instance: &Rc<RefCell<Instance>>,
    ) -> Result<(), Signal> {
        let r = apart(self.shadow_active, || {
            self.permission_gate_call_decided(object, routine, instance)
        });
        self.shadow_unit("call", r)
    }

    pub(crate) fn permission_page_open_denied(&mut self, object: usize) -> Result<bool, Signal> {
        match apart(self.shadow_active, || self.permission_page_open_denied_decided(object)) {
            Ok(true) if self.shadow_active => {
                let name = self.engine.program.objects.heads()[object].name.clone();
                self.shadow_note(
                    "would deny",
                    "page open",
                    &format!("Page {name} has to close. [FormAbort:Permission]"),
                );
                Ok(false)
            }
            Err(e) if self.shadow_active => {
                self.shadow_signal("page open", &e);
                Ok(false)
            }
            r => r,
        }
    }

    /// `ReadPermission` and `WritePermission`: the answer a restricted session would give, false noted and true returned.
    pub(crate) fn permission_answer(&mut self, rec: &crate::records::Rec, method: RecordOp) -> Result<Value, Signal> {
        let r = apart(self.shadow_active, || self.permission_answer_decided(rec, method));
        if !self.shadow_active {
            return r;
        }
        let table = {
            let t = rec.borrow().table as usize;
            self.engine.program.objects.heads()[t].name.clone()
        };
        match r {
            Ok(Value::Boolean(false)) => {
                self.shadow_note(
                    "would deny",
                    "permission query",
                    &format!("{method:?} of {table} would answer false"),
                );
                Ok(Value::Boolean(true))
            }
            Err(e) => {
                self.shadow_signal("permission query", &e);
                Ok(Value::Boolean(true))
            }
            r => r,
        }
    }

    /// AccessByPermission: a control the runner's sets would leave off the page is noted and stays.
    pub(crate) fn access_by_permission_hidden(&self, guard: &str, opened_under: &[String]) -> Result<bool, Signal> {
        match apart(self.shadow_active, || {
            self.access_by_permission_hidden_decided(guard, opened_under)
        }) {
            Ok(true) if self.shadow_active => {
                self.shadow_note(
                    "would deny",
                    "accessbypermission",
                    &format!("`{}` would leave the control off the page", guard.trim()),
                );
                Ok(false)
            }
            Err(e) if self.shadow_active => {
                self.shadow_signal("accessbypermission", &e);
                Ok(false)
            }
            r => r,
        }
    }

    pub(crate) fn effective_permission_levels(&self, kind: i32, id: u32) -> Result<Option<Levels>, Signal> {
        match apart(self.shadow_active, || {
            self.effective_permission_levels_decided(kind, id)
        }) {
            Ok(Some(l)) if self.shadow_active => {
                self.shadow_note(
                    "unknown",
                    "effective permission",
                    &format!("kind {kind} id {id} would answer {l:?}"),
                );
                Ok(None)
            }
            Err(e) if self.shadow_active => {
                self.shadow_signal("effective permission", &e);
                Ok(None)
            }
            r => r,
        }
    }
}

#[cfg(test)]
mod tests {
    use crate::permissions::SetModel;
    use crate::{Engine, Session};
    use al_builtins::assumptions::take_hits;

    const SRC: &str = r#"
table 50100 Row
{
    fields { field(1; Id; Integer) { } field(2; Active; Boolean) { } }
    keys { key(PK; Id) { } }
}
table 50101 Other { fields { field(1; Id; Integer) { } } keys { key(PK; Id) { } } }
permissionset 50102 "SH OTHER" { Assignable = true; Permissions = tabledata Other = R; }
codeunit 50103 Reader
{
    procedure Seed()
    var
        R: Record Row;
    begin
        R.Id := 1;
        R.Insert();
    end;

    procedure CountActive(): Integer
    var
        R: Record Row;
    begin
        R.SetRange(Active, true);
        exit(R.Count());
    end;
}
"#;

    /// What `CountActive` answers, the assumptions it marks and the notes it leaves, with and without the shadow run of a set that
    /// gives no Read on the table.
    fn count_active(shadow: bool) -> (String, usize, Vec<String>) {
        let l = al_testkit::compile(SRC);
        let mut s = Session::new(Engine::new(l.program.clone(), al_testkit::blocked(&l)));
        let reader = (s.engine.program.objects.iter().position(|o| o.name == "Reader")).expect("Reader");
        let run = |s: &mut Session, routine: &str| {
            let r = (s.engine.program.objects[reader]
                .routines
                .iter()
                .position(|r| r.name == routine))
            .expect("routine");
            let inst = s.codeunit_instance(reader);
            format!(
                "{:?}",
                s.call(reader, r, inst, vec![]).map(|(v, _)| v).expect("no error")
            )
        };
        run(&mut s, "Seed");
        if shadow {
            s.permissions = SetModel::of(&s.engine).compose(&["SH OTHER".to_string()]);
            s.shadow_active = true;
            al_builtins::value::set_born_restricted(true);
        }
        take_hits();
        let answer = run(&mut s, "CountActive");
        al_builtins::value::set_born_restricted(false);
        al_builtins::permission_shadow::drain("count");
        (answer, take_hits().len(), al_builtins::permission_shadow::take_all())
    }

    /// The test runs on as without the switch, so it carries the same assumptions (al-runner issue 7854, review of PR 10879).
    #[test]
    fn a_denial_that_is_only_noted_marks_no_assumption() {
        let (plain, marks, notes) = count_active(false);
        assert_eq!((marks, notes.len()), (0, 0));
        let (shadowed, marks, notes) = count_active(true);
        assert_eq!((shadowed, marks), (plain, 0));
        assert!(
            matches!(notes.as_slice(), [n] if n.contains("would deny\trecord") && n.contains("50100 Row Read")),
            "{notes:?}"
        );
    }

    /// A table that the decision loads is loaded for the test too.
    #[test]
    fn only_the_marks_of_a_load_outlive_a_noted_decision() {
        use super::{Assumption, apart, assume};
        take_hits();
        assume(Assumption::PermissionsNotEnforced);
        let decide = || {
            assume(Assumption::InherentPermissionsIndirectAndObjects);
            assume(Assumption::PackageAutoIncrementFromOne);
        };
        apart(true, decide);
        let kept = take_hits();
        assert_eq!(kept.len(), 2, "{kept:?}");
        assert!(!kept.contains(&Assumption::InherentPermissionsIndirectAndObjects));
        apart(false, decide);
        assert_eq!(take_hits().len(), 2);
    }
}
