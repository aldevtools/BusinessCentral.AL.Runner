//! SingleInstance codeunits whose state the run found somewhere no pin covers (al-runner issue 8239). The caller that
//! found it marks the instance (`Instance::unmeasured`): [`Session::mark_single_unmeasured`] when what it holds is not
//! BC's value, then every read of one of its globals by name is refused, from any code (a test, session-open code, the
//! runner's steps around a test, a handler, a subscriber a RecordRef write reaches), and a write reads nothing and runs
//! (`List.Add` on such a global that holds a list it may change is a write: [`receiver_unread`], [`unread_value`]);
//! [`Session::mark_single_assumed`] when an assumption entry gives BC's value, then every such read marks the entry;
//! [`Session::mark_single_assumed_in_test`] when the entry's probe measured reads from test code and session-open code
//! only, then a read in a handler function or in one of the runner's steps around a test ([`Session::in_runner_step`])
//! is refused;
//! [`Session::mark_singles_held`] marks what the run's held login left (its reads mark the held login's entries);
//! `replace_single_assumed` swaps one entry for another and `refuse_single_assumed` one entry for the refusal. The read
//! checks it ([`read`], from `Session::global_value`, interp.rs). [`Session::marked_uses_in`] notes, while code runs,
//! which marked instances had a global read or written (`marked_read`, `marked_wrote`), and whether any codeunit's global
//! was written. The mark is on the instance: it moves with it to a later session (`take_single_instances`,
//! `adopt_single_instances`) and goes when the session drops it (`reset_single_instances`). Set by al-testrun
//! `partner_login::raise`.

use crate::Session;
use al_builtins::assumptions::Assumption;
use al_builtins::native::Signal;
use al_builtins::value::{HeldGlobals, Instance, SingleMark, Value};
use std::cell::RefCell;
use std::rc::Rc;

/// What code in a [`Session::marked_uses_in`] scope did with the globals of marked single instances: the codeunits (object
/// index order) whose instance had one read by name, and those whose instance had one written; whether a global of
/// any codeunit instance, marked or not, was written; and whether one of an instance of an object that is not
/// SingleInstance was.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct MarkedUses {
    pub read: Vec<usize>,
    pub wrote: Vec<usize>,
    pub wrote_global: bool,
    pub wrote_not_single: bool,
    /// Per object index (any instance, marked or not) the globals written while the scope ran, `None` for every global of
    /// the instance ([`Session::note_global_written`]).
    pub written: std::collections::BTreeMap<usize, Option<std::collections::BTreeSet<usize>>>,
    /// A write that `written` does not name: to a global of an instance that is no SingleInstance codeunit's one of the
    /// session (a table extension's, another codeunit instance's, a page's), or one whose changing a value cannot be told
    /// (a builtin's write-back into a field or element of a global).
    pub wrote_other: bool,
}

impl MarkedUses {
    /// Notes global `g` of an instance of object `object` written (`None`: every global of it).
    fn note_written(&mut self, object: usize, g: Option<usize>) {
        use std::collections::btree_map::Entry;
        match (self.written.entry(object), g) {
            (Entry::Vacant(e), g) => {
                e.insert(g.map(|g| [g].into()));
            }
            (Entry::Occupied(mut e), Some(g)) => {
                if let Some(set) = e.get_mut() {
                    set.insert(g);
                }
            }
            (Entry::Occupied(mut e), None) => {
                e.insert(None);
            }
        }
    }
}

/// The global slot a place starts from (`G`, `G.Field`, `G[i]`, `G[i].Field`).
pub(crate) fn root_global(p: &al_ir::Place) -> Option<usize> {
    match p {
        al_ir::Place::Global(g) => Some(*g),
        al_ir::Place::Index(base, _) | al_ir::Place::Field(base, _) => root_global(base),
        _ => None,
    }
}

/// One source of [`Session::mark_singles_held`]: the marks, the codeunits whose instances carry them (`None`: every one), and
/// per codeunit the globals the source left something in (`None`: every global of every instance).
#[derive(Clone, Copy)]
pub struct HeldSource<'a>(
    pub al_builtins::assumptions::HitBits,
    pub Option<&'a std::collections::BTreeSet<usize>>,
    pub Option<&'a std::collections::BTreeMap<usize, std::collections::BTreeSet<usize>>>,
);

impl Session {
    /// Marks the single instance of codeunit `object`, if the session has one: what it holds is not BC's value, for `why`.
    pub fn mark_single_unmeasured(&mut self, object: usize, why: Rc<str>) {
        if let Some(inst) = self.singletons.get(&object) {
            inst.borrow_mut().unmeasured = Some(SingleMark::Refused(why));
        }
    }

    /// Marks the single instance of codeunit `object`, if the session has one and it carries no mark yet: what it holds is
    /// BC's value by assumption entry `a`.
    pub fn mark_single_assumed(&mut self, object: usize, a: Assumption) {
        self.mark_single(object, SingleMark::Assumed(a));
    }

    /// Like [`Session::mark_single_assumed`], for an entry whose probe measured reads from test methods, the code they reach
    /// and session-open code only: a read in a handler function or one of the runner's steps is refused
    /// ([`Session::single_marked_read`]).
    pub fn mark_single_assumed_in_test(&mut self, object: usize, a: Assumption) {
        self.mark_single(object, SingleMark::AssumedInTest(a));
    }

    /// Gives the single instances the session holds the mark [`SingleMark::Held`], per source `(marks, which, globals)`: the
    /// instances of the codeunits `which` selects (`None`: every one) carry `marks`, and the marks of every source that
    /// selects an instance carry them together. A read of one of their globals marks those entries; `globals` (`None`:
    /// every global) names per codeunit the globals of its instance the source left something in, and a read of another
    /// global of it does not mark them (a codeunit it has no entry for: every global). Returned are the marks of the
    /// sources that marked no instance, because one they select already carries another mark (its reads then do what that
    /// mark says, so the caller keeps those marks for every test).
    pub fn mark_singles_held(&mut self, sources: &[HeldSource]) -> al_builtins::assumptions::HitBits {
        use al_builtins::assumptions::HitBits;
        let other = |i: &Rc<RefCell<Instance>>| !matches!(i.borrow().unmeasured, None | Some(SingleMark::Held(_)));
        let mut refused = HitBits::EMPTY;
        // The marks an instance already carries stay: the sources add to them (a later trigger run or operation never narrows
        // what an earlier one or the held login marked).
        let mut marked: std::collections::BTreeMap<usize, HeldGlobals> = Default::default();
        for &HeldSource(marks, which, globals) in sources {
            let chosen = || {
                (self.singletons.iter())
                    .filter(|(o, _)| which.is_none_or(|w| w.contains(o)))
                    .map(|(o, i)| (*o, i))
            };
            if chosen().any(|(_, i)| other(i)) {
                refused = refused | marks;
                continue;
            }
            for (o, i) in chosen() {
                let held = marked.entry(o).or_insert_with(|| match &i.borrow().unmeasured {
                    Some(SingleMark::Held(h)) => h.clone(),
                    _ => HeldGlobals::default(),
                });
                held.add(marks, globals.and_then(|g| g.get(&o)));
            }
        }
        for (o, marks) in marked {
            self.singletons[&o].borrow_mut().unmeasured = Some(SingleMark::Held(marks));
        }
        refused
    }

    /// A setup of `Global Triggers` the session asked before and now takes again (globaltriggers.rs `global_setup`): what
    /// that ask read of the held login counts again, as the answer comes from it. Its reads of an instance with the mark
    /// [`SingleMark::Held`] now (the mark the instance carries in this codeunit, which an earlier codeunit's ask did not
    /// see), and the held login's marks and watched tables it read ([`crate::held_login::AskReads`]).
    pub(crate) fn reads_again(&mut self, uses: &MarkedUses, held: &crate::held_login::AskReads) {
        for o in &uses.read {
            if let Some(i) = self.singletons.get(o)
                && let Some(SingleMark::Held(held)) = &i.borrow().unmeasured
            {
                al_builtins::assumptions::add_hit_bits(held.any());
            }
        }
        held.again(&mut self.store);
    }

    /// Gives the live instance of `object` the mark `mark` unless it holds one already.
    fn mark_single(&mut self, object: usize, mark: SingleMark) {
        if let Some(inst) = self.singletons.get(&object) {
            let mut inst = inst.borrow_mut();
            if inst.unmeasured.is_none() {
                inst.unmeasured = Some(mark);
            }
        }
    }

    /// Runs `f`, one of the test runner's steps around a test: its own code and triggers, the reset steps and the test
    /// codeunit's OnRun (al-testrun `al_runner.rs`, `runner_reset.rs`, `run.rs`).
    pub fn in_runner_step<T>(&mut self, f: impl FnOnce(&mut Self) -> T) -> T {
        self.runner_steps += 1;
        let r = f(self);
        self.runner_steps -= 1;
        r
    }

    /// Runs `f`, the test codeunit the runner's own code runs (al-testrun `al_runner.rs` `Host`), outside the runner's step.
    pub fn outside_runner_step<T>(&mut self, f: impl FnOnce(&mut Self) -> T) -> T {
        let steps = std::mem::take(&mut self.runner_steps);
        let r = f(self);
        self.runner_steps = steps;
        r
    }

    /// Whether a handler function (a routine with a handler attribute) is on the call stack.
    fn in_handler(&self) -> bool {
        let objects = &self.engine.program.objects;
        let handler = |o: usize, r: usize| {
            (objects.get(o).and_then(|o| o.routines.get(r))).is_some_and(|r| {
                r.attributes
                    .iter()
                    .any(|a| crate::ui::UiKind::from_attribute(&a.name).is_some())
            })
        };
        (self.call_stack.iter().zip(&self.frames)).any(|(c, &o)| !c.event && handler(o, c.routine))
    }

    /// A read of a global of a single instance with `mark` (`Session::global_value`): refused, or the entry marked.
    pub(crate) fn single_marked_read(&self, mark: &SingleMark, global: usize) -> Result<(), Signal> {
        match mark {
            SingleMark::AssumedInTest(a) if self.runner_steps > 0 || self.in_handler() => {
                Err(Signal::unsupported(format!(
                    "a read in {} of a SingleInstance codeunit's global kept through assumption {}, whose probe \
                     measured reads from test code and session-open code only",
                    if self.runner_steps > 0 {
                        "a step of the test runner"
                    } else {
                        "a handler function"
                    },
                    a.info().id
                )))
            }
            _ => read(mark, global),
        }
    }

    /// Runs `f` and returns, with its result, the codeunits whose marked single instance had a global read by name, or
    /// written, while it ran, from any code it reached. A scope inside another adds its uses to the outer one too
    /// (`globaltriggers.rs` `global_setup` in al-testrun `suite_rows::write`).
    pub fn marked_uses_in<T>(&mut self, f: impl FnOnce(&mut Self) -> T) -> (T, MarkedUses) {
        let outer = self.events.marked_uses.replace(MarkedUses::default());
        let r = f(self);
        let mut uses = std::mem::replace(&mut self.events.marked_uses, outer).unwrap_or_default();
        for v in [&mut uses.read, &mut uses.wrote] {
            v.sort_unstable();
            v.dedup();
        }
        if let Some(o) = &mut self.events.marked_uses {
            o.read.extend_from_slice(&uses.read);
            o.wrote.extend_from_slice(&uses.wrote);
            o.wrote_global |= uses.wrote_global;
            o.wrote_not_single |= uses.wrote_not_single;
            o.wrote_other |= uses.wrote_other;
            for (&object, g) in &uses.written {
                match g {
                    None => o.note_written(object, None),
                    Some(set) => set.iter().for_each(|&g| o.note_written(object, Some(g))),
                }
            }
        }
        (r, uses)
    }

    /// A read of a global of the marked single instance of codeunit `object` (`Session::global_value`), noted by the
    /// [`Session::marked_uses_in`] scope that runs.
    pub(crate) fn marked_read(&mut self, object: usize) {
        if let Some(u) = &mut self.events.marked_uses {
            u.read.push(object);
        }
    }

    /// A write of a global of `inst` that reads nothing of it (interp.rs `put_global`, a record assigned in place,
    /// `ClearAll`, the write-back of a `var` parameter that stands for the global), noted by the
    /// [`Session::marked_uses_in`] scope that runs: always as a global written, and by codeunit when `inst` carries a mark.
    /// A builtin's write-back counts even when it hands back the value the global holds, which `put_global` does not note
    /// as a SingleInstance write (`single_wrote_back`) nor as a global written (`note_global_written`): stricter only, since
    /// such a scope then refuses or loses the mark.
    #[inline]
    pub(crate) fn marked_wrote(&mut self, inst: &Rc<RefCell<Instance>>) {
        let Some(u) = &mut self.events.marked_uses else {
            return;
        };
        u.wrote_global = true;
        let i = inst.borrow();
        u.wrote_not_single |= !self.engine.object_facts[i.object as usize].single_instance;
        if i.unmeasured.is_some() {
            u.wrote.push(i.object as usize);
        }
    }

    /// A write of global `g` of `inst` (`None`: every global of it), whatever it writes and whether or not the value changes,
    /// noted by the [`Session::marked_uses_in`] scope that runs (`MarkedUses::written`; read by al-vm
    /// `records/xrec_written.rs`). Every funnel of a global write calls it: `write_as` (assignment, compound
    /// assignment, a builtin's write-back, a `var` write-back, and a write into a field or element of a global), the
    /// write-backs of an event's `var` parameters, `ClearAll`, a clear of shared codeunit state, and the `Op::SingleWrite` of
    /// a builtin that changes a global in place.
    #[inline]
    pub(crate) fn note_global_written(&mut self, inst: &Rc<RefCell<Instance>>, g: Option<usize>) {
        if self.events.marked_uses.is_none() {
            return;
        }
        let object = inst.borrow().object as usize;
        let single = self.singletons.get(&object).is_some_and(|s| Rc::ptr_eq(s, inst));
        if let Some(u) = &mut self.events.marked_uses {
            if single {
                u.note_written(object, g);
            } else {
                u.wrote_other = true;
            }
        }
    }

    /// A store into a field or an element of global `g` of `inst` (`Session::write_as`): a write, except a builtin's
    /// write-back that does not change its operand in place (`builtin_writes::in_place`), which may hand back a changed
    /// value that cannot be compared here: that one is a write `written` does not name (`MarkedUses::wrote_other`).
    pub(crate) fn note_nested_store(&mut self, inst: &Rc<RefCell<Instance>>, g: usize, how: crate::var_option::Store) {
        match how {
            crate::var_option::Store::Builtin(id) if crate::builtin_writes::in_place(id).is_none() => {
                if let Some(u) = &mut self.events.marked_uses {
                    u.wrote_other = true;
                }
            }
            _ => self.note_global_written(inst, Some(g)),
        }
    }

    /// Whether a single instance of the session carries the mark of assumption entry `a` (al-testrun `al_runner.rs`: the
    /// test runner's rows are written on a setup ask such an instance may have answered).
    pub fn holds_single_assumed(&self, a: Assumption) -> bool {
        (self.singletons.keys()).any(|&o| self.single_holds_assumed(o, a))
    }

    /// Whether the single instance of codeunit `object`, if the session has one, carries the mark of assumption entry `a`.
    pub fn single_holds_assumed(&self, object: usize, a: Assumption) -> bool {
        (self.singletons.get(&object)).is_some_and(
            |i| matches!(i.borrow().unmeasured, Some(SingleMark::Assumed(x) | SingleMark::AssumedInTest(x)) if x == a),
        )
    }

    /// Marks the single instance of codeunit `object` with assumption entry `to`, if the session has one and its mark is
    /// exactly entry `from`: a later change kept through `to`, whose text covers the earlier one too (al-testrun
    /// `partner_login::raise`).
    pub fn replace_single_assumed(&mut self, object: usize, from: Assumption, to: Assumption) {
        self.swap_single_assumed(object, from, SingleMark::Assumed(to));
    }

    /// Marks the single instance of codeunit `object` refused for `why`, if the session has one and its mark is exactly
    /// entry `from`: code no entry covers changed what it holds (al-testrun `suite_rows::write`).
    pub fn refuse_single_assumed(&mut self, object: usize, from: Assumption, why: Rc<str>) {
        self.swap_single_assumed(object, from, SingleMark::Refused(why));
    }

    fn swap_single_assumed(&mut self, object: usize, from: Assumption, to: SingleMark) {
        if let Some(inst) = self.singletons.get(&object) {
            let mut inst = inst.borrow_mut();
            if matches!(inst.unmeasured, Some(SingleMark::Assumed(a) | SingleMark::AssumedInTest(a)) if a == from) {
                inst.unmeasured = Some(to);
            }
        }
    }
}

/// Whether builtin `id` may write its receiver and read nothing it held, so a global as its receiver loads with
/// `Op::LoadGlobalUnread`: `List.Add`. Whether it reads nothing is decided at run time on the value ([`unread_value`]). A
/// later read of the list checks the mark. `Dictionary.Add` raises on a key the dictionary holds: a read.
pub(crate) fn receiver_unread(id: al_builtins::builtin_id::BuiltinId) -> bool {
    id == al_builtins::builtin_id::ids::LIST_ADD_1
}

/// Whether `List.Add` reads nothing of `v`, the value its receiver global holds: a list that is not read-only, to which it
/// adds an entry whatever the list holds. On the read-only list of `Enum.Ordinals` / `Enum.Names` it raises
/// (corpus:"LT CS Collections"/EnumOrdinals_Mutations, collections.rs `with_list`), and on any other value it refuses: both
/// read the value, so the mark is checked.
pub(crate) fn unread_value(v: &Value) -> bool {
    matches!(v, Value::List(l) if !l.borrow().read_only)
}

/// A read of a global of a marked single instance: refused, or the assumption entry marked.
pub(crate) fn read(mark: &SingleMark, global: usize) -> Result<(), Signal> {
    match mark {
        SingleMark::Refused(why) => Err(Signal::unsupported(why.to_string())),
        SingleMark::Assumed(a) | SingleMark::AssumedInTest(a) => {
            al_builtins::assumptions::assume(*a);
            Ok(())
        }
        SingleMark::Held(held) => {
            al_builtins::assumptions::add_hit_bits(held.reading(global));
            Ok(())
        }
    }
}

#[cfg(test)]
mod tests {
    use super::HeldSource;
    use crate::{Engine, Session};
    use al_builtins::assumptions::{self as a, Assumption, HitBits};
    use al_builtins::native::Signal;
    use al_builtins::value::{Instance, Value, Value::Integer};
    use std::cell::RefCell;
    use std::rc::Rc;

    const SRC: &str = r#"
codeunit 50101 Memo
{
    SingleInstance = true;
    var
        Entries: List of [Integer];
        Keyed: Dictionary of [Integer, Integer];
    procedure Add(V: Integer)
    begin
        Entries.Add(V);
    end;
    procedure Count(): Integer
    begin
        exit(Entries.Count());
    end;
    procedure AddKey(V: Integer)
    begin
        Keyed.Add(V, V);
    end;
    procedure SetOrdinals()
    begin
        Entries := Enum::Shade.Ordinals();
    end;
}
enum 50102 Shade
{
    value(0; Light) { }
    value(1; Dark) { }
}
"#;

    type Call = Box<dyn Fn(&mut Session, &str, Vec<Value>) -> (Result<(Value, Vec<Value>), Signal>, bool)>;

    /// A session over [`SRC`] and a call of one of Memo's procedures on its single instance: the result and whether the
    /// call marked `HubLoginLaterRunners`.
    fn memo() -> (Session, Call) {
        let l = al_testkit::compile(SRC);
        let mut s = Session::new(Engine::new(l.program.clone(), al_testkit::blocked(&l)));
        let inst: Rc<RefCell<Instance>> = s.codeunit_instance(0);
        let call = move |s: &mut Session, routine: &str, args| {
            let ri = (s.engine.program.objects[0].routines.iter())
                .position(|r| r.name == routine)
                .expect("routine");
            a::clear_hits();
            let r = s.call(0, ri, inst.clone(), args);
            (r, a::take_hit_bits().has(Assumption::HubLoginLaterRunners))
        };
        (s, Box::new(call))
    }

    fn held() -> HitBits {
        HitBits::EMPTY.with(Assumption::HubLoginLaterRunners)
    }

    fn xrec_mark() -> HitBits {
        HitBits::EMPTY.with(Assumption::XRecInsertDeleteCall)
    }

    // A later source that marks the instance adds to the marks an earlier one left: a read of a global the earlier one named
    // still marks its entry (a trigger run that wrote one global, then another that wrote another).
    #[test]
    fn later_held_source_adds_to_the_globals_of_an_earlier_one() {
        let (mut s, call) = memo();
        let entries: std::collections::BTreeSet<usize> = [0].into();
        let keyed: std::collections::BTreeSet<usize> = [1].into();
        let which: std::collections::BTreeSet<usize> = [0].into();
        let first = [(0, entries.clone())].into();
        let second = [(0, keyed)].into();
        assert_eq!(
            s.mark_singles_held(&[HeldSource(held(), Some(&which), Some(&first))]),
            HitBits::EMPTY
        );
        assert_eq!(
            s.mark_singles_held(&[HeldSource(xrec_mark(), Some(&which), Some(&second))]),
            HitBits::EMPTY
        );
        let (r, hit) = call(&mut s, "Count", vec![]);
        assert!(
            r.is_ok() && hit,
            "a read of the first source's global after the second: {r:?} {hit}"
        );
    }

    // A source that names globals never narrows the marks the held login put on every global of the instance.
    #[test]
    fn a_source_with_globals_keeps_the_marks_for_every_global() {
        let (mut s, call) = memo();
        assert_eq!(s.mark_singles_held(&[HeldSource(held(), None, None)]), HitBits::EMPTY);
        let which: std::collections::BTreeSet<usize> = [0].into();
        let written = [(0, [1].into())].into();
        assert_eq!(
            s.mark_singles_held(&[HeldSource(xrec_mark(), Some(&which), Some(&written))]),
            HitBits::EMPTY
        );
        let (r, hit) = call(&mut s, "Count", vec![]);
        assert!(r.is_ok() && hit, "a read of a global the login marked: {r:?} {hit}");
    }

    // `List.Add` on a global of a marked single instance writes it and reads nothing it held: no mark, no refusal. A later
    // read of the list marks or refuses as before. `Dictionary.Add` reads the keys (it raises on one it holds): a read.
    #[test]
    fn list_add_on_a_marked_global_reads_nothing() {
        let (mut s, call) = memo();
        assert_eq!(s.mark_singles_held(&[HeldSource(held(), None, None)]), HitBits::EMPTY);
        let (r, hit) = call(&mut s, "Add", vec![Integer(1)]);
        assert!(r.is_ok() && !hit, "List.Add marks: {r:?}");
        let (r, hit) = call(&mut s, "Count", vec![]);
        assert!(matches!(r, Ok((Integer(1), _))) && hit, "Count after Add: {r:?} {hit}");
        let (r, hit) = call(&mut s, "AddKey", vec![Integer(1)]);
        assert!(r.is_ok() && hit, "Dictionary.Add stays a read: {r:?}");
        s.mark_single_unmeasured(0, "probe".into());
        assert!(call(&mut s, "Add", vec![Integer(2)]).0.is_ok());
        assert!(matches!(call(&mut s, "Count", vec![]).0, Err(Signal::Unsupported(_))));
    }

    // `List.Add` on the read-only list of `Enum.Ordinals` raises (corpus:"LT CS Collections"/EnumOrdinals_Mutations): it
    // reads whether the list is read-only, so a held instance marks and a refused one refuses.
    #[test]
    fn list_add_on_a_read_only_list_reads_it() {
        let (mut s, call) = memo();
        assert!(call(&mut s, "SetOrdinals", vec![]).0.is_ok());
        assert_eq!(s.mark_singles_held(&[HeldSource(held(), None, None)]), HitBits::EMPTY);
        let (r, hit) = call(&mut s, "Add", vec![Integer(1)]);
        assert!(
            matches!(r, Err(Signal::Error(_))) && hit,
            "held read-only List.Add: {r:?} {hit}"
        );
        s.mark_single_unmeasured(0, "probe".into());
        let (r, _) = call(&mut s, "Add", vec![Integer(1)]);
        assert!(
            matches!(r, Err(Signal::Unsupported(_))),
            "refused read-only List.Add: {r:?}"
        );
    }

    /// Memo's instance as the object-0 entry a source names its written globals by (`Entries` is global 0, `Keyed` 1).
    fn wrote(globals: &[usize]) -> std::collections::BTreeMap<usize, std::collections::BTreeSet<usize>> {
        [(0, globals.iter().copied().collect())].into()
    }

    // A source that names the globals it left something in marks a read of those only (xRec trigger writes `Keyed`: a read
    // of `Entries` runs clean, a read of `Keyed` marks); a source without names marks every read, and two sources on one
    // instance mark together.
    #[test]
    fn a_held_mark_names_the_globals_it_covers() {
        let (mut s, call) = memo();
        let only = std::collections::BTreeSet::from([0]);
        let keyed = wrote(&[1]);
        assert_eq!(
            s.mark_singles_held(&[HeldSource(held(), Some(&only), Some(&keyed))]),
            HitBits::EMPTY
        );
        let (r, hit) = call(&mut s, "Count", vec![]);
        assert!(r.is_ok() && !hit, "read of an unwritten global stays clean: {r:?}");
        let (r, hit) = call(&mut s, "AddKey", vec![Integer(1)]);
        assert!(r.is_ok() && hit, "read of a written global marks: {r:?}");

        let (mut s, call) = memo();
        let sources = [
            HeldSource(held(), Some(&only), Some(&keyed)),
            HeldSource(held(), None, None),
        ];
        assert_eq!(s.mark_singles_held(&sources), HitBits::EMPTY);
        let (r, hit) = call(&mut s, "Count", vec![]);
        assert!(r.is_ok() && hit, "a source without names marks every read: {r:?}");

        let (mut s, call) = memo();
        let (entries, both) = (wrote(&[0]), wrote(&[1]));
        let sources = [
            HeldSource(held(), Some(&only), Some(&entries)),
            HeldSource(held(), Some(&only), Some(&both)),
        ];
        assert_eq!(s.mark_singles_held(&sources), HitBits::EMPTY);
        assert!(call(&mut s, "Count", vec![]).1 && call(&mut s, "AddKey", vec![Integer(2)]).1);
    }
}
