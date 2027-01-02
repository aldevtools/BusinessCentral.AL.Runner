//! Which Global Triggers setups (`globaltriggers.rs`) the session of one test codeunit hands on to the next one's in BC's
//! order, where BC runs the codeunits in one session.
//!
//! BC asks for a table once per session, also across tests (corpus:"LT Table Trigger Setup Calls"/Setup_AskedPerTable), and
//! runs the codeunits in one session (corpus:"CU P7 B Reader"/P7B_ReadsWhatThePreviousTestCodeunitLeft), so a later codeunit
//! takes the first answer (test LGH_Disabled_InsertUnasked of "LGH Read Disabled", open corpus PR 2755, measures the two
//! steps together). That codeunit's asker runs under Disabled isolation and commits; the codeunits that take the answer run
//! under all three isolations, one after the other (LGH_Codeunit_InsertUnasked, LGH_Function_InsertUnasked there).
//!
//! An ask moves when a record write in the session's company made it. That answer also stands for a write in another company
//! (corpus:"LT AZ Event Tests"/GlobalTriggerSetup_SecondCompany).
//!
//! Every other answer stays in its session, and the next codeunit asks again: what BC keeps of an ask by a write in another
//! company, of one whose work is rolled back, and after a manual subscriber of the setup was bound or unbound, is not
//! measured.
//!
//! A session `StartSession` starts, in any company, is not the session of the test codeunits: no moved answer stands in its company open or its
//! codeunit, and the test's session goes on with the moved answers afterwards (`Session::set_moved_setups_aside`).
//!
//! Entry points: `Session::begin_setup_moves`, `Session::global_setups_to_move`, `Session::adopt_setups`.

use crate::Session;
use crate::globaltriggers::{GlobalSetup, SETUP_ASK, SETUP_MASK};
use al_builtins::assumptions::HitBits;
use std::collections::HashMap;

/// The setups that move, by table object, each with the marks its ask made.
pub(crate) type MovedSetups = HashMap<usize, (GlobalSetup, HitBits)>;

/// What the session knows of its setups' way to the next codeunit.
#[derive(Debug, Default)]
pub(crate) struct SetupMoves {
    /// The codeunit's code runs under Disabled isolation ([`Session::begin_setup_moves`]): its asks may move.
    own_asks: bool,
    /// A manual subscriber of the setup was bound in this session, or one bound earlier came with it.
    bound: bool,
    known: HashMap<usize, Known>,
}

/// Where a setup that may move comes from.
#[derive(Debug)]
enum Known {
    /// The codeunit's code asked. `marks`: what the ask rests on. `rollbacks`: `Session::rollbacks` then.
    Asked { marks: HitBits, rollbacks: u64 },
    /// An earlier codeunit's session asked. `marks`: what that ask rests on. `own`: the answer this session's login got, which
    /// it stands in for. `taken`: a write of this session took it.
    Moved {
        marks: HitBits,
        own: Option<GlobalSetup>,
        taken: bool,
    },
    /// An ask whose answer stays in this session. `marks`: what it rests on.
    Stays { marks: HitBits },
}

/// A moved setup of a table that a started session does not see ([`Session::set_moved_setups_aside`]).
pub(crate) struct SetAside {
    table: usize,
    setup: GlobalSetup,
    known: Known,
}

impl SetupMoves {
    /// Notes a take of the setup of `table`, and gives the marks of its ask when it is the first take of a moved answer.
    fn first_take(&mut self, table: usize) -> Option<HitBits> {
        match self.known.get_mut(&table) {
            Some(Known::Moved { marks, taken, .. }) if !*taken => {
                *taken = true;
                Some(*marks)
            }
            _ => None,
        }
    }
}

impl Session {
    /// The session takes `setup`, the one it holds for `table`. The first take of a moved answer carries what the ask it
    /// stands in for would: its marks, and what it read of the held login as [`Session::carry_ask_marks`] says. A later take
    /// is one after an ask of this session ([`Session::reads_again`]).
    pub(crate) fn setup_taken(&mut self, table: usize, setup: &GlobalSetup) {
        let Some(marks) = self.events.setup_moves.first_take(table) else {
            return self.reads_again(&setup.uses, &setup.held);
        };
        al_builtins::assumptions::add_hit_bits(marks);
        let ((), held) = self.held_reads_in(|s| s.reads_again(&setup.uses, &setup.held));
        self.carry_ask_marks(&held);
    }

    /// Before a session `StartSession` starts, in this company or another (`Session::start_session`): BC asks once per table and session
    /// (corpus:"LT Table Trigger Setup Calls"/Setup_AskedPerTable), so that session takes no moved answer. It finds what this
    /// one's login asked, as where no answer moved.
    pub(crate) fn set_moved_setups_aside(&mut self) -> Vec<SetAside> {
        let setups = &mut self.events.global_setups;
        let known = &mut self.events.setup_moves.known;
        let moved: Vec<usize> = (known.iter())
            .filter(|(_, k)| matches!(k, Known::Moved { .. }))
            .map(|(table, _)| *table)
            .collect();
        (moved.into_iter())
            .filter_map(|table| {
                let setup = setups.remove(&table)?;
                let known = known.remove(&table)?;
                if let Known::Moved { own: Some(own), .. } = &known {
                    setups.insert(table, own.clone());
                }
                Some(SetAside { table, setup, known })
            })
            .collect()
    }

    /// The started session ended, and this one is in its own company again: the moved answers stand again, in place of what the
    /// started session asked. Where no answer moved, an ask of its codeunit in this company stands for the starting test's
    /// later writes. So the moved answer counts as taken where that ask made every mark of it: the starting test carries them
    /// all. Otherwise the first test that takes the answer carries them. A bind in the started session ends the moves as
    /// [`Session::binding_ends_setup_moves`] does.
    pub(crate) fn put_moved_setups_back(&mut self, aside: Vec<SetAside>) {
        let setups = &mut self.events.global_setups;
        let moves = &mut self.events.setup_moves;
        for SetAside {
            table,
            setup,
            mut known,
        } in aside
        {
            if let Known::Moved { marks, own, taken } = &mut known
                && !*taken
            {
                if moves.bound {
                    continue;
                }
                *taken = own.is_none()
                    && setups.contains_key(&table)
                    && matches!(moves.known.get(&table), Some(Known::Stays { marks: asked }) if marks.without(*asked) == HitBits::EMPTY);
            }
            setups.insert(table, setup);
            moves.known.insert(table, known);
        }
    }

    /// The login ended and the codeunit's own code follows.
    pub fn begin_setup_moves(&mut self) {
        self.events.setup_moves.own_asks = self.hub_disabled;
    }

    /// The session asked for the setup of `table`; `marks` are those the ask made.
    pub(crate) fn note_setup_asked(&mut self, table: usize, marks: HitBits) {
        let rollbacks = self.rollbacks;
        let own_company = self.write_in_own_company_runs(table);
        let moves = &mut self.events.setup_moves;
        let known = match moves.own_asks && own_company && !self.background_session {
            true => Known::Asked { marks, rollbacks },
            false => Known::Stays { marks },
        };
        moves.known.insert(table, known);
    }

    /// The setups the next codeunit's session takes, each with every mark of its ask. The session keeps the setups too: its
    /// end may still ask whether a write raises an event.
    pub(crate) fn global_setups_to_move(&self) -> MovedSetups {
        let moves = &self.events.setup_moves;
        if moves.bound || self.setup_subscriber_live() {
            return MovedSetups::new();
        }
        let committed = |at: u64| at == self.rollbacks && !self.writes_pending();
        (moves.known.iter())
            .filter_map(|(table, known)| {
                let marks = match *known {
                    Known::Stays { .. } => return None,
                    Known::Asked { rollbacks, .. } if !committed(rollbacks) => return None,
                    Known::Asked { marks, .. } | Known::Moved { marks, .. } => marks,
                };
                Some((*table, (self.events.global_setups.get(table)?.clone(), marks)))
            })
            .collect()
    }

    /// Takes over the setups an earlier codeunit asked: the first answer stands, also for a table this session's own login
    /// asked again. The marks of that second answer stay on it. The bindings that move are in the session already.
    pub(crate) fn adopt_setups(&mut self, moved: MovedSetups) {
        if self.setup_subscriber_live() {
            self.events.setup_moves.bound = true;
        }
        if self.events.setup_moves.bound {
            return;
        }
        for (table, (mut first, marks)) in moved {
            let own = self.events.global_setups.remove(&table);
            if let Some(own) = &own {
                first.held.add_marks(own.held.marks());
            }
            self.events.global_setups.insert(table, first);
            let taken = false;
            (self.events.setup_moves.known).insert(table, Known::Moved { marks, own, taken });
        }
    }

    /// An instance of codeunit `object` was bound or unbound. When it subscribes to the setup, no setup moves on, and the next
    /// write of a table whose moved answer no write took yet finds the session as its login left it.
    pub(crate) fn binding_ends_setup_moves(&mut self, object: usize) {
        if !self.subscribes_to_setup(object) {
            return;
        }
        self.events.setup_moves.bound = true;
        let setups = &mut self.events.global_setups;
        self.events.setup_moves.known.retain(|table, known| {
            let Known::Moved { own, taken: false, .. } = known else {
                return true;
            };
            setups.remove(table);
            setups.extend(own.take().map(|own| (*table, own)));
            false
        });
    }

    /// Whether an instance of a manual subscriber of the setup is bound.
    fn setup_subscriber_live(&self) -> bool {
        self.live_binding_instances()
            .filter_map(std::rc::Weak::upgrade)
            .any(|i| self.subscribes_to_setup(i.borrow().object as usize))
    }

    /// Whether codeunit `object` subscribes to one of the two events that make up the setup.
    fn subscribes_to_setup(&self, object: usize) -> bool {
        let events = &self.engine.events;
        events.has_global_triggers
            && (0..self.engine.program.objects[object].routines.len()).any(|routine| {
                (events.subscriptions_of(object, routine).iter()).any(|(publisher, event)| {
                    *publisher == events.global_key && [SETUP_ASK, SETUP_MASK].contains(event)
                })
            })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_builtins::assumptions::{Assumption, add_hit_bits, take_hit_bits};

    /// A moved answer whose first taker is a runner step (a test codeunit's OnRun that deletes) leaves the held login's marks
    /// off, as an ask made there does (`Session::carry_ask_marks`): no test reads the answer. A test's own take carries them.
    #[test]
    fn a_first_take_in_a_runner_step_leaves_the_marks_of_the_held_login_to_a_test_that_takes_it() {
        let l = al_testkit::compile("codeunit 50100 C { }");
        let mut s = Session::new(crate::Engine::new(l.program.clone(), al_testkit::blocked(&l)));
        take_hit_bits();
        let login = HitBits::EMPTY.with(Assumption::HubDisabledLoginOnce);
        let of_ask = HitBits::EMPTY.with(Assumption::ClearSharedCodeunit);
        let ((), held) = s.held_reads_in(|_| add_hit_bits(login));
        let setup = GlobalSetup {
            held,
            ..Default::default()
        };
        s.adopt_setups([(0, (setup.clone(), of_ask))].into());
        s.in_runner_step(|s| s.setup_taken(0, &setup));
        assert_eq!(take_hit_bits(), of_ask);
        s.setup_taken(0, &setup);
        assert_eq!(take_hit_bits(), login);
    }

    /// An ask of a started session with some of the marks of the moved answer leaves all of them to the test that takes it; one
    /// with every mark leaves none.
    #[test]
    fn an_ask_of_a_started_session_takes_a_moved_answer_only_with_every_mark_of_it() {
        let l = al_testkit::compile("codeunit 50100 C { }");
        let one = HitBits::EMPTY.with(Assumption::HubDisabledLoginOnce);
        let both = one.with(Assumption::ClearSharedCodeunit);
        for (asked, left) in [(HitBits::EMPTY, both), (one, both), (both, HitBits::EMPTY)] {
            let mut s = Session::new(crate::Engine::new(l.program.clone(), al_testkit::blocked(&l)));
            let setup = GlobalSetup::default();
            s.adopt_setups([(0, (setup.clone(), both))].into());
            let aside = s.set_moved_setups_aside();
            s.events.global_setups.insert(0, setup.clone());
            s.events.setup_moves.known.insert(0, Known::Stays { marks: asked });
            take_hit_bits();
            s.put_moved_setups_back(aside);
            assert_eq!(take_hit_bits(), HitBits::EMPTY);
            s.setup_taken(0, &setup);
            assert_eq!(take_hit_bits(), left);
        }
    }
}
