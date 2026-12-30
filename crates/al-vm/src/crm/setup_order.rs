//! The setup of the database events at the first write of a CRM table with a trigger of its own.
//!
//! The first write of a table asks the subscribers of `Global Triggers` for that setup (globaltriggers.rs). Whether BC asks before or
//! after the table's own trigger is not pinned for a CRM table (docs/probes-needed.md, last section). The cells of
//! corpus:"SES CRM Triggered Tests" make such first writes in an app whose dependencies subscribe, and their subscribers fill
//! SingleInstance caches. So the runner asks first and serves the write only when the other order gives AL code the same:
//!
//! - the ask left nothing but changed SingleInstance codeunits, the trigger reads none of those, and the globals of the
//!   record hold the same as before (they may share a list or a temporary table with such a codeunit);
//! - the trigger left nothing the ask could have read: it changes its record only.
//!
//! Every other first write refuses. Entry point: [`Session::crm_trigger_with_setup`].

use crate::globaltriggers::GlobalOp;
use crate::setup_ask_left::BeforeAsk;
use crate::state_render::Render;
use crate::{MarkedUses, Session};
use al_builtins::native::Signal;
use al_builtins::value::{RecordState, SingleMark};
use al_data::TableDef;
use std::cell::RefCell;
use std::collections::BTreeSet;
use std::rc::Rc;

const ORDER: &str = "a subscriber to the setup of the database events whose order with the trigger AL code could tell";

impl Session {
    /// Runs `trigger`, the write trigger of `t` for `op`, with the ask of the setup when this is the table's first write (module doc).
    /// `refuse` makes a refusal from its reason; an error `trigger` raises comes back as it is.
    pub(super) fn crm_trigger_with_setup<T>(
        &mut self,
        t: &TableDef,
        rec: &Rc<RefCell<RecordState>>,
        op: GlobalOp,
        refuse: &dyn Fn(&str) -> Signal,
        trigger: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<(), Signal> {
        let first = self.engine.events.has_global_triggers && !self.global_setup_cached(t.object as usize);
        let before_ask = first.then(|| (self.before_order(t), self.held_by_globals(rec)));
        let enabled = match self.global_enabled(t, op) {
            Err(Signal::Error(_)) => {
                return Err(refuse(
                    "a subscriber that raises an error when the database events are set up",
                ));
            }
            other => other?,
        };
        if enabled {
            return Err(refuse("whether the database trigger runs"));
        }
        let Some((before_ask, held)) = before_ask else {
            return trigger(self).map(drop);
        };
        let uses = self.global_setup(t)?.uses;
        let Some(changed) = self.singles_since(&before_ask, &uses) else {
            return Err(refuse(ORDER));
        };
        if !changed.is_empty() && held.is_none_or(|held| self.held_by_globals(rec) != Some(held)) {
            return Err(refuse(ORDER));
        }
        let before_trigger = self.before_order(t);
        let why = refuse(ORDER);
        let marks = self.refuse_singles(&changed, &why);
        let (ran, uses) = self.marked_uses_in(trigger);
        for (object, mark) in marks {
            if let Some(i) = self.singletons.get(&object) {
                i.borrow_mut().unmeasured = mark;
            }
        }
        ran?;
        let left = self.singles_since(&before_trigger, &uses);
        if uses.wrote_global || left.is_none_or(|singles| !singles.is_empty()) {
            return Err(why);
        }
        Ok(())
    }

    /// What the globals of `rec`'s table hold, with everything they reach: a list or a temporary table one of them shares with
    /// a SingleInstance codeunit shows here what the ask changed in it. `None`: a value with no comparable form.
    fn held_by_globals(&self, rec: &Rc<RefCell<RecordState>>) -> Option<(String, Vec<String>)> {
        let mut render = Render::new(self);
        let held = render.table_globals(&rec.borrow().globals, 0).ok()?;
        Some((held, render.lines))
    }

    /// Marks the single instances of `objects`, so that a read of their globals refuses with `why`; gives the marks they had.
    fn refuse_singles(&mut self, objects: &BTreeSet<usize>, why: &Signal) -> Vec<(usize, Option<SingleMark>)> {
        let why: Rc<al_builtins::refusal::Refusal> = Rc::new(match why {
            Signal::Unsupported(refusal) => refusal.clone(),
            _ => ORDER.into(),
        });
        (objects.iter())
            .filter_map(|o| {
                let mark = Some(SingleMark::Refused(why.clone()));
                let had = std::mem::replace(&mut self.singletons.get(o)?.borrow_mut().unmeasured, mark);
                Some((*o, had))
            })
            .collect()
    }

    /// [`BeforeAsk::of`] with the runner's own flag for hidden keys off, which the CRM trigger may have set (`run_crm_write_trigger`):
    /// no state of the code that runs.
    fn before_order(&mut self, t: &TableDef) -> BeforeAsk {
        let marked = std::mem::take(&mut self.appended_key_marked);
        let before = BeforeAsk::of(self, t.object as usize);
        self.appended_key_marked = marked;
        before
    }

    /// [`BeforeAsk::changed_singles`] against a [`Session::before_order`].
    fn singles_since(&mut self, before: &BeforeAsk, uses: &MarkedUses) -> Option<BTreeSet<usize>> {
        let marked = std::mem::take(&mut self.appended_key_marked);
        let changed = before.changed_singles(self, uses);
        self.appended_key_marked = marked;
        changed
    }
}
