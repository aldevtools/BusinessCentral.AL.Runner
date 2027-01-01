//! Manual bindings held through the globals of a page (al-runner issue 6924).
//!
//! A page's trigger calls a codeunit held in a global of the page, and that codeunit binds a manual subscriber held in a
//! global of its own (a license controller). A binding lives as long as the bound instance (codeunits/
//! corpus:"Test Event Manual Binding"/ManualSubscriber_Test09a_BindsAndDeliberatelyNeverUnbinds, corpus:"Test Event Manual Binding"/ManualSubscriber_Test09b_RebindOnSameInstanceAfterPriorTestNeverUnbound, Contract 9), and here the page instance is what holds it. Real BC drops the page
//! instance, and with it the binding (corpus codeunits/TestEventManualBinding.al, Contract 11):
//! - while the page is open the binding fires (:277 Test11a);
//! - a TestPage's page drops it when the TestPage closes, its variable still in scope (:302 Test11c), and so the next test
//!   does not see it (:291 Test11b);
//! - a page no variable holds drops it when it closes: `Page.RunModal(Page::X)` (:317 Test11d) and `Page.Run(Page::X)`
//!   under a PageHandler (:355 Test11g);
//! - a Page variable keeps it after its `RunModal` while the variable is in scope (:330 Test11e), and drops it once the
//!   variable is gone (:343 Test11f).
//!
//! - a local TestPage left open drops it once its variable is gone: at the end of the test method (:393 Test11j) or of a
//!   helper procedure (:404 Test11k); while the variable is in scope it fires (:379 Test11i).
//!
//! A run ends its page's bindings when it returns, not at a `TestPage.Close()` in its handler, and a page whose close
//! OnQueryClosePage refused never ends them (`Holder`; assumption `dialog-close-refused`, cells P7_*).
//!
//! Where only a `Trap()` leads to the page instance (`PageHeld::by_trap`), one rule is assumption
//! `page-binding-trap-close`: the binding ends when that page ends. That is the TestPage's close, or the drop of the open
//! page with its last variables (a helper returns, the test method ends). Measured: the eight root page types of
//! `trap_end_measured`, a global of the page or of a page extension, bound by OnOpenPage, an action (no TestPage finds one
//! on the two dialog types) or a procedure before the Run; a global of a part or of its page extension, the part a ListPart,
//! CardPart or List, in either area, hidden or not (entry text has the cells), bound by the part's OnOpenPage, a host
//! procedure before the Run or a host control's OnValidate. BC runs no OnOpenPage of a `Visible = false` part, nor of a
//! FactBoxes part on NavigatePage and the two dialog types (al-runner issue 12458); the runner does. A `Visible = false`
//! part bound before the Run keeps its binding (al-runner issue 12463). `Clear` of an open TestPage is refused. A refused
//! close keeps the binding without any mark. An unknown holder does not move with the instance.
//!
//! The runtime's page values form a reference cycle (`CurrPage` in the page's globals holds the page), so a page never
//! drops by itself: the binding is ended here, by one rule (`page_fate`). Refused when an event would reach the binding: a
//! Page variable's non-modal `Run` of a page type no cell measured, while the variable is in scope. Entry points:
//! `note_page_instance` (by `page_instance`), `note_page_binding` (by `subscription`), `answer_run` (a run and its end),
//! `prune_page_held` (by `mark_closed` and `event_targets`), `page_bindings_asked` (by `event_targets`),
//! `note_page_var_run` (by the Page variable's `Run`/`RunModal`).

use std::cell::RefCell;
use std::collections::{HashMap, HashSet};
use std::rc::{Rc, Weak};

use crate::pages::{PageState, st_of};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::value::{Instance, Value};

use crate::Session;

type Inst = Rc<RefCell<Instance>>;
type St = Rc<RefCell<PageState>>;
/// The instances a frame on the call stack runs on (`Session::running_instances`).
type Running = HashSet<*const RefCell<Instance>>;

/// A manual binding whose bound instance the globals of a page reached when it was made.
pub(crate) struct PageHeld {
    instance: Weak<RefCell<Instance>>,
    /// The subscriber codeunit of `instance`.
    subscriber: usize,
    /// The root page of the page tree (a part maps to the page that hosts it).
    page: Weak<RefCell<PageState>>,
    holder: Holder,
    /// Only a `Trap()`'s adoption of the page instance leads to the holder (`move_page_held`, `note_page_binding`).
    by_trap: bool,
}

/// What a binding a page made lives as long as.
enum Holder {
    /// The page instance ([`Session::page_fate`]).
    Page,
    /// The page instance, but whether that still holds it is not pinned: an event that would reach the binding is refused.
    Unknown,
    /// The test session: OnQueryClosePage refused the close, so the form and all it holds stay, whoever showed it and whatever
    /// becomes of the variable (P7_*_r, P7_*_r_next; a RunObject action RO_*_r, a TestPage TP_*_r, a handler error ERR_*_r). Business Central ends it with the test codeunit, but for a
    /// Run the platform closed, whose binding the next test codeunit of the session still sees (P8B_SeesTheFirst).
    Session(#[expect(dead_code, reason = "keeps the bound instance, and with it the binding, alive")] Inst),
    /// Nothing: a Page variable's Run ended it with its form (P7_*_r_var_*_a), or `by_trap` the page's close did. Kept for
    /// the mark of an event that does not reach it: while the variable lives, or `by_trap` as long as the session
    /// ([`PageHeld::trap_ended`]).
    Ended,
}

impl PageHeld {
    /// The mark a trapped page's close leaves: it refers to no page and no instance, one per subscriber, and stays for the
    /// test codeunit's session, so a later event of the subscriber is flagged.
    fn trap_ended(&self) -> bool {
        self.by_trap && matches!(self.holder, Holder::Ended)
    }
}

/// No entry of `held` can be read: every reader matches an entry by its bound instance (`page_bindings_asked`,
/// `forget_page_held`) or drops it when the instance is gone (`prune_page_held`), so one whose instance is gone is as none;
/// an ended one is as none once its page is gone.
pub(crate) fn no_live_page_held(held: &[PageHeld]) -> bool {
    held.iter().all(|h| match h.holder {
        Holder::Ended if h.by_trap => false,
        Holder::Ended => h.page.strong_count() == 0,
        _ => h.instance.strong_count() == 0,
    })
}

/// Code can still run code of the page `st`: it is open, a variable holds it, or it is a part of a page that lives or
/// whose own code runs now. A page's own `CurrPage` globals and its host's part lists keep it from being dropped and do
/// not count: they stay after the close of a page nothing holds (al-runner issue 11042). `st` is the caller's one handle
/// on the page. A page in no part list whose code runs while nothing holds it is not counted.
fn page_lives(st: &St, running: &Running) -> bool {
    let (open, host, runs) = {
        let s = st.borrow();
        let runs =
            (s.instance.iter().chain(s.ext_instances.iter().map(|(_, i)| i))).any(|i| running.contains(&Rc::as_ptr(i)));
        (s.open, s.host.as_ref().and_then(|(h, _)| h.upgrade()), runs)
    };
    if open {
        return true;
    }
    let listed = host.as_ref().map_or(0, |h| {
        let h = h.borrow();
        let parts = h.parts.iter().chain(&h.closed_parts).chain(&h.hidden_parts);
        parts.filter(|(_, part)| Rc::ptr_eq(part, st)).count()
    });
    (listed > 0 && runs) || page_outside_refs(st) > 1 + listed || host.is_some_and(|h| page_lives(&h, running))
}

/// Open, or held by anything outside its own `CurrPage` globals, a part list included.
fn page_open_or_referenced(st: &St) -> bool {
    st.try_borrow().map_or(true, |b| b.open) || page_outside_refs(st) > 1
}

/// A page of `EventState::pages_with_instance` or `PageClients::trap_adopted` that lives ([`page_lives`]).
/// `drop_finished_pages` drops the others at any note; only the `CurrPage.Run()` gate still reads the parts among them
/// (`EventState::gone_parts`).
fn page_with_instance_lives(p: &Weak<RefCell<PageState>>, running: &Running) -> bool {
    p.upgrade().is_some_and(|st| page_lives(&st, running))
}

/// A page of `EventState::page_var_runs` a variable still holds; `drop_finished_pages` drops the others.
fn page_var_run_lives(p: &Weak<RefCell<PageState>>) -> bool {
    p.upgrade().is_some_and(|st| page_outside_refs(&st) > 1)
}

/// No page of `pages_with_instance` still lives ([`page_with_instance_lives`]).
pub(crate) fn no_live_page_with_instance(pages: &[Weak<RefCell<PageState>>]) -> bool {
    // Asked at an install boundary, where no frame runs.
    !pages.iter().any(|p| page_with_instance_lives(p, &Running::new()))
}

/// No page of `page_var_runs` still lives ([`page_var_run_lives`]).
pub(crate) fn no_live_page_var_run(pages: &[Weak<RefCell<PageState>>]) -> bool {
    !pages.iter().any(page_var_run_lives)
}

/// What became of the page that holds a binding.
#[derive(Clone, Copy, PartialEq)]
enum Fate {
    /// The page instance lives: the binding fires.
    Lives,
    /// The page instance is gone, and with it every binding only it held.
    Gone,
    /// As `Gone`, by the end of a Page variable's Run while the variable lives (assumption `dialog-close-refused`).
    Released,
    /// Its close was refused: the form stays, and with it every binding it holds.
    Refused,
    /// Not pinned.
    Unknown,
}

impl Session {
    /// The page states that may have a page instance: those `page_instance` made (`EventState::pages_with_instance`) and the
    /// TestPage variables a `Trap()` handed an instance to (`PageClients::trap_adopted`). One state can be in both. Ask here
    /// "which page holds this instance", never one of the two lists.
    pub(crate) fn page_states_with_instance(&self) -> impl Iterator<Item = St> + '_ {
        (self.events.pages_with_instance.iter().chain(&self.pages.trap_adopted)).filter_map(Weak::upgrade)
    }

    /// The page instance of `from` moved to `to` (`adopt_instance`): so does every binding it holds. A `Page` variable whose
    /// codeunit bound before the trapped `Run` ends it at the TestPage's close (assumption `page-binding-trap-close`). One
    /// whose holder is unknown stays where it is, and so does its refusal.
    pub(crate) fn move_page_held(&mut self, from: &St, to: &St) {
        if !self.trap_end_measured(to) {
            return;
        }
        for h in &mut self.events.page_held {
            if matches!(h.holder, Holder::Page) && h.page.as_ptr() == Rc::as_ptr(from) {
                h.page = Rc::downgrade(to);
                h.by_trap = true;
            }
        }
    }

    /// A page got its instance: a binding its code makes can be held by the page (`note_page_binding`).
    pub(crate) fn note_page_instance(&mut self, st: &St) {
        let n = self.events.pages_with_instance.len();
        if n >= 64 && n.is_power_of_two() {
            self.drop_finished_pages();
        }
        self.events.pages_with_instance.push(Rc::downgrade(st));
    }

    /// A `Trap()` gave the TestPage variable `st` the instance of the page AL code ran.
    pub(crate) fn note_trap_adopted(&mut self, st: &St) {
        self.pages.trap_adopted.retain(|p| p.as_ptr() != Rc::as_ptr(st));
        let n = self.pages.trap_adopted.len();
        if n >= 64 && n.is_power_of_two() {
            self.drop_finished_pages();
        }
        self.pages.trap_adopted.push(Rc::downgrade(st));
    }

    /// Drops the pages nothing can run code of any more (a closed page no variable holds, and its parts) from the lists
    /// `Session::every_page_holding_rec` walks, so that a record call does not pay for the pages that are gone.
    fn drop_finished_pages(&mut self) {
        let running = self.running_instances();
        let lives = |p: &Weak<RefCell<PageState>>| page_with_instance_lives(p, &running);
        self.events.page_var_runs.retain(page_var_run_lives);
        let events = &mut self.events;
        events.pages_with_instance.retain(|p| {
            let kept = lives(p);
            if !kept && p.upgrade().is_some_and(|st| page_open_or_referenced(&st)) {
                events.gone_parts.push(p.clone());
            }
            kept
        });
        self.pages.trap_adopted.retain(lives);
    }

    /// Built once per walk of a page list, not once per page.
    fn running_instances(&self) -> Running {
        self.call_stack.iter().map(|f| f.instance).collect()
    }

    /// Whether `st` is the only page of its page object that has an instance and is open or referenced, the parts of closed
    /// pages included (`EventState::gone_parts`). `run_by_currpage` tells `CurrPage.Run()` from a Page variable's `Run()`
    /// by the object of the calling code alone; with a second page of the same object, the caller can be that other page
    /// running a variable of its own type.
    pub(crate) fn only_live_page_of_its_object(&self, st: &St) -> bool {
        let object = st.borrow().object;
        (self.events.pages_with_instance.iter().chain(&self.events.gone_parts))
            .filter_map(Weak::upgrade)
            .filter(page_open_or_referenced)
            .all(|p| Rc::ptr_eq(&p, st) || p.try_borrow().is_ok_and(|b| b.object != object))
    }

    /// A Page variable's `Run` or `RunModal` (`modal`) shows `st`, with the record `SetRecord` gave it.
    pub(crate) fn run_page_var(&mut self, st: &St, modal: bool) -> Result<Value, Signal> {
        self.note_cleared_read(st);
        self.raise_registered_form(st, modal)?;
        if modal {
            self.note_unpinned_next_use(st);
            let used = st.borrow().ran || st.borrow().instance.is_some();
            st.borrow_mut().unmeasured_before_run = used;
        }
        self.drop_what_the_trap_took(st);
        let record = st.borrow().set_record.clone();
        self.note_page_var_run(st, !modal);
        // `CurrPage.Run()` runs from the page's own code; a Page variable's `Run()` from other code.
        let object = st.borrow().object as usize;
        let variable_run = !modal && self.frames.last() != Some(&object);
        st.borrow_mut().run_by_currpage = !modal && !variable_run;
        if variable_run {
            self.note_page_run(st, crate::pages::PageRunCall::of_variable(st));
        } else {
            st.borrow_mut().page_run = None;
        }
        let r = self.run_page_ui(st, record, modal)?;
        if variable_run {
            self.end_variable_run(st)?;
        }
        Ok(r)
    }

    /// A Page variable's `Run` (`modeless`) or `RunModal` shows `st`.
    fn note_page_var_run(&mut self, st: &St, modeless: bool) {
        self.events
            .page_var_runs
            .retain(|p| p.strong_count() > 0 && p.as_ptr() != Rc::as_ptr(st));
        if modeless {
            self.events.page_var_runs.push(Rc::downgrade(st));
        }
    }

    /// `BindSubscription` bound `inst`: notes the page whose globals reach it, if any.
    pub(crate) fn note_page_binding(&mut self, inst: &Inst) {
        let mut holder = None;
        for st in self.page_states_with_instance() {
            let root = root_page(&st);
            let made_here = (self.events.pages_with_instance.iter()).any(|p| p.as_ptr() == Rc::as_ptr(&st));
            if (made_here || self.trap_end_measured(&root)) && Graph::from_page(&root).index(inst).is_some() {
                holder = Some((Rc::downgrade(&root), !made_here));
                break;
            }
        }
        self.drop_finished_pages();
        if let Some((page, by_trap)) = holder {
            self.events.page_held.push(PageHeld {
                instance: Rc::downgrade(inst),
                page,
                subscriber: inst.borrow().object as usize,
                holder: Holder::Page,
                by_trap,
            });
        }
    }

    /// A Bind or Unbind of `inst`: what a page held no longer decides its binding.
    pub(crate) fn forget_page_held(&mut self, inst: &Inst) {
        self.events
            .page_held
            .retain(|h| h.trap_ended() || (h.instance.strong_count() > 0 && h.instance.as_ptr() != Rc::as_ptr(inst)));
    }

    /// Hands the page of AL code's Run or RunModal to its handler and closes it (`answer_page`). The run holds the page's
    /// bindings until it returns, also after a `TestPage.Close()` in the handler (P7_*_test_*: `closed;SUB`). A RunObject action
    /// does not: an allowed Close() ends them at once (RO_*_test_a).
    pub(crate) fn answer_run(&mut self, st: &St, handler: crate::pages::Handler, modal: bool) -> Result<Value, Signal> {
        st.borrow_mut().run_answering = true;
        let answered = self.answer_page(st, handler, modal);
        {
            let mut s = st.borrow_mut();
            s.run_answering = false;
            // A RunModal that raises takes the form from its variable (`clear_failed_page_var`; PART_H_m_var_test_a).
            if answered.is_err() {
                s.modal_run = crate::pages::ModalRun::Other;
                s.variable_runs.handler_raised |= !modal;
            }
        }
        self.prune_page_held();
        answered
    }

    /// Ends every binding that only a gone page held, and marks the ones whose fate is not pinned.
    pub(crate) fn prune_page_held(&mut self) {
        if self.events.page_held.is_empty() {
            return;
        }
        let entries = std::mem::take(&mut self.events.page_held);
        let mut keep = Vec::new();
        let mut ended = Vec::new();
        for mut h in entries {
            if matches!(h.holder, Holder::Session(_)) || h.trap_ended() {
                keep.push(h);
                continue;
            }
            let Some(st) = h.page.upgrade() else {
                continue;
            };
            if let Holder::Ended = h.holder {
                if page_outside_refs(&st) > 1 {
                    keep.push(h);
                }
                continue;
            }
            if h.instance.strong_count() == 0 {
                continue;
            }
            // A refused close of a page only a `Trap()` gave the binding: it stays in the session like any unheld one,
            // which passes no assumption.
            if h.by_trap && st.borrow().close.refused() {
                continue;
            }
            let fate = self.page_fate(&st);
            match fate {
                Fate::Lives => {
                    h.holder = Holder::Page;
                    keep.push(h);
                }
                Fate::Refused => {
                    if let Some(inst) = h.instance.upgrade() {
                        h.holder = Holder::Session(inst);
                        keep.push(h);
                    }
                }
                Fate::Unknown => {
                    h.holder = Holder::Unknown;
                    keep.push(h);
                }
                Fate::Gone | Fate::Released => {
                    let graph = Graph::from_page(&st);
                    drop(st);
                    if graph.held_only_by_page(&h.instance) {
                        ended.push(h.instance.as_ptr());
                        if h.by_trap {
                            (h.holder, h.instance, h.page) = (Holder::Ended, Weak::new(), Weak::new());
                            if !keep
                                .iter()
                                .any(|k: &PageHeld| k.trap_ended() && k.subscriber == h.subscriber)
                            {
                                keep.push(h);
                            }
                        } else if fate == Fate::Released {
                            h.holder = Holder::Ended;
                            keep.push(h);
                        }
                    }
                }
            }
        }
        self.events.page_held = keep;
        if !ended.is_empty() {
            self.events
                .bindings
                .retain(|b| b.instance.strong_count() > 0 && !ended.contains(&b.instance.as_ptr()));
            self.sync_active_instances();
        }
    }

    /// The page types whose end is measured for a binding the page or a part of it holds (P7_*, TYPE_*, PART_H_*).
    fn binding_end_measured(&self, st: &St) -> bool {
        use al_ir::PageType::{Card, ConfirmationDialog, Document, List, ListPlus, StandardDialog, Worksheet};
        matches!(
            self.page_type(st),
            Some(Card | List | StandardDialog | ConfirmationDialog | Document | Worksheet | ListPlus)
        )
    }

    /// The root page types, and the page types of their parts, whose end at the TestPage's close is measured for a holder
    /// only a `Trap()` leads to (assumption `page-binding-trap-close`). Of a part nothing else is read: BC ended the binding
    /// in every area and with every part property measured. A host of another type, or with a part whose page is of another
    /// type (AL0269 warns, the app compiles; BC raises on the Run of those measured), keeps the binding as before.
    fn trap_end_measured(&self, st: &St) -> bool {
        let host = self.binding_end_measured(st) || matches!(self.page_type(st), Some(al_ir::PageType::NavigatePage));
        let part_type = |page: usize| self.engine.object_facts[page].page_type_lower();
        host && (crate::pages::page_of(&self.engine, st).controls.iter())
            .filter_map(|c| c.part_page)
            .all(|page| matches!(part_type(page), "listpart" | "cardpart" | "list"))
    }

    /// What became of the root page `st` (see the module comment for the pins).
    fn page_fate(&self, st: &St) -> Fate {
        let outside = page_outside_refs(st) > 1;
        let var_run = self.events.page_var_runs.iter().any(|p| p.as_ptr() == Rc::as_ptr(st));
        let s = st.borrow();
        // A Page variable that never ran holds its instance like a codeunit variable does (types/operators-expressions/
        // corpus:"LT Y73 Object Tests"/Page_OwnType_And_Codeunit_Variable binds a global of one); once the variable is gone it
        // is not pinned.
        // A page still open that no variable holds any more (a local TestPage left open at the end of a test method or of
        // a helper procedure) is gone: TestEventManualBinding.al:393 Test11j, :404 Test11k (and :379 Test11i: it lives
        // while its variable is in scope).
        if s.open {
            return if outside { Fate::Lives } else { Fate::Gone };
        }
        if !s.ran {
            return if outside { Fate::Lives } else { Fate::Unknown };
        }
        let (answering, measured) = (s.run_answering, self.binding_end_measured(st));
        if answering && measured {
            return Fate::Lives;
        }
        if measured && s.close.refused() {
            return Fate::Refused;
        }
        if var_run {
            return match (outside, measured && !s.variable_runs.handler_raised) {
                (true, true) => Fate::Released,
                (true, false) => Fate::Unknown,
                (false, _) => Fate::Gone,
            };
        }
        match s.modal_run {
            crate::pages::ModalRun::Variable if outside => Fate::Lives,
            _ => Fate::Gone,
        }
    }

    /// An event asks for the bound instances of codeunit `subscriber`: passes the assumption where the run of a page decides
    /// whether one is still bound, and refuses where that is not pinned.
    pub(crate) fn page_bindings_asked(&self, subscriber: usize) -> Result<(), Signal> {
        let mut unknown = None;
        for h in self.events.page_held.iter().filter(|h| h.subscriber == subscriber) {
            if h.trap_ended() {
                assume(Assumption::PageBindingTrapClose);
                continue;
            }
            let assumed = match h.holder {
                Holder::Session(_) | Holder::Ended => true,
                Holder::Page => (h.page.upgrade()).is_some_and(|p| p.borrow().run_answering && !p.borrow().open),
                Holder::Unknown => {
                    unknown = unknown.or(Some(h));
                    false
                }
            };
            if assumed {
                assume(Assumption::DialogCloseRefused);
            }
        }
        let Some(h) = unknown else {
            return Ok(());
        };
        let program = &self.engine.program;
        let page = h
            .page
            .upgrade()
            .map(|p| program.objects[p.borrow().object as usize].name.clone())
            .unwrap_or_default();
        Err(Signal::unsupported(format!(
            "a manual subscription of codeunit {} bound through the globals of page {page} would receive an event, and \
             whether that page still holds it is not pinned (a Page variable after its non-modal Run; al-runner issue \
             6924)",
            program.objects[subscriber].name,
        )))
    }
}

/// The page that hosts the part `st`, up to the root of the tree.
fn root_page(st: &St) -> St {
    let mut at = st.clone();
    loop {
        let host = at.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        match host {
            Some(h) => at = h,
            None => return at,
        }
    }
}

/// The references to `st` from outside its own page tree, plus the caller's own one: the `CurrPage` globals of its
/// instances do not count.
pub(crate) fn page_outside_refs(st: &St) -> usize {
    let mut own = 0;
    for inst in tree_instances(st) {
        for g in &inst.borrow().globals {
            if let Value::TestPage(p) = g
                && Rc::ptr_eq(st_of(p), st)
            {
                own += 1;
            }
        }
    }
    Rc::strong_count(st).saturating_sub(own)
}

/// The instances of the page tree of `st`: the page's, its extensions' and those of its parts (open, closed or hidden).
fn tree_instances(st: &St) -> Vec<Inst> {
    let mut out = Vec::new();
    let mut todo = vec![st.clone()];
    while let Some(p) = todo.pop() {
        let p = p.borrow();
        out.extend(p.instance.iter().cloned());
        out.extend(p.ext_instances.iter().map(|(_, i)| i.clone()));
        for (_, child) in p.parts.iter().chain(&p.closed_parts).chain(&p.hidden_parts) {
            todo.push(child.clone());
        }
    }
    out
}

/// The codeunit instances the globals of a page tree reach, with the references between them.
struct Graph {
    /// The page tree's own instances first (`roots` of them), then the codeunits they reach; one reference each.
    nodes: Vec<Inst>,
    roots: usize,
    /// For each node, the references to it from the globals of the nodes (codeunit variables and arrays of them).
    refs_in: Vec<usize>,
    edges: Vec<Vec<usize>>,
}

impl Graph {
    fn from_page(st: &St) -> Graph {
        let mut nodes = tree_instances(st);
        nodes.dedup_by(|a, b| Rc::ptr_eq(a, b));
        let roots = nodes.len();
        let mut at: HashMap<*const RefCell<Instance>, usize> =
            nodes.iter().enumerate().map(|(i, n)| (Rc::as_ptr(n), i)).collect();
        let mut refs_in = vec![0; roots];
        let mut edges = Vec::new();
        let mut i = 0;
        while i < nodes.len() {
            let mut out = Vec::new();
            let mut held = Vec::new();
            for g in &nodes[i].borrow().globals {
                codeunits_in(g, &mut held);
            }
            for c in held {
                let j = *at.entry(Rc::as_ptr(&c)).or_insert_with(|| {
                    nodes.push(c.clone());
                    refs_in.push(0);
                    nodes.len() - 1
                });
                refs_in[j] += 1;
                out.push(j);
            }
            edges.push(out);
            i += 1;
        }
        Graph {
            nodes,
            roots,
            refs_in,
            edges,
        }
    }

    fn index(&self, inst: &Inst) -> Option<usize> {
        self.nodes.iter().position(|n| Rc::ptr_eq(n, inst))
    }

    /// Whether nothing outside the page tree reaches `inst`: no codeunit the tree reaches on the way to it has a
    /// reference from elsewhere (a variable of a running routine, a SingleInstance codeunit, another object's global).
    fn held_only_by_page(&self, inst: &Weak<RefCell<Instance>>) -> bool {
        let Some(target) = self.nodes.iter().position(|n| Rc::as_ptr(n) == inst.as_ptr()) else {
            return false;
        };
        // The graph's own reference to each node is the 1.
        let outside = |i: usize| Rc::strong_count(&self.nodes[i]) > self.refs_in[i] + 1;
        let mut live: Vec<bool> = (0..self.nodes.len()).map(|i| i >= self.roots && outside(i)).collect();
        let mut todo: Vec<usize> = (0..self.nodes.len()).filter(|&i| live[i]).collect();
        while let Some(i) = todo.pop() {
            for &j in &self.edges[i] {
                if !live[j] {
                    live[j] = true;
                    todo.push(j);
                }
            }
        }
        target >= self.roots && !live[target]
    }
}

/// The codeunit instances `v` holds: a codeunit variable, or the cells of an array of them.
pub(crate) fn codeunits_in(v: &Value, out: &mut Vec<Inst>) {
    match v {
        Value::Codeunit(c) => out.push(c.clone()),
        Value::Array(cells) => {
            for c in cells.borrow().iter() {
                codeunits_in(c, out);
            }
        }
        _ => {}
    }
}
