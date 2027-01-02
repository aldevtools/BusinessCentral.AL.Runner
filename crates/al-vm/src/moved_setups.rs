//! Which Global Triggers setups (`globaltriggers.rs`) the session of one test codeunit hands on to the next one's in BC's
//! order, where BC runs the codeunits in one session.
//!
//! BC asks for a table once per session, also across tests (corpus:"LT Table Trigger Setup Calls"/Setup_AskedPerTable), and
//! runs the codeunits in one session (corpus:"CU P7 B Reader"/P7B_ReadsWhatThePreviousTestCodeunitLeft), so a later codeunit
//! takes the first answer (test LGH_Disabled_InsertUnasked of "LGH Read Disabled", open corpus PR 2755, measures the two
//! steps together). That codeunit's asker runs under Disabled isolation and commits; the codeunits that take the answer run
//! under all three isolations, one after the other (LGH_Codeunit_InsertUnasked, LGH_Function_InsertUnasked there).
//!
//! Every other answer stays in its session, and the next codeunit asks again: what BC keeps of an ask whose work is rolled
//! back, and after a manual subscriber of the setup was bound or unbound, is not measured.
//!
//! Entry points: `Session::begin_setup_moves`, `Session::global_setups_to_move`, `Session::adopt_setups`.

use crate::Session;
use crate::globaltriggers::{GlobalSetup, SETUP_ASK, SETUP_MASK};
use al_builtins::assumptions::HitBits;
use std::collections::HashMap;

/// The setups that move, by table object.
pub(crate) type MovedSetups = HashMap<usize, GlobalSetup>;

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
    /// An earlier codeunit's session asked, and no write of this one took the answer yet. `own`: the answer this session's
    /// login got, which it stands in for.
    Waiting { own: Option<GlobalSetup> },
    /// As `Waiting`, and a write took the answer.
    Taken,
}

impl SetupMoves {
    /// The session takes the setup of `table` again.
    pub(crate) fn taken(&mut self, table: usize) {
        if let Some(known @ Known::Waiting { .. }) = self.known.get_mut(&table) {
            *known = Known::Taken;
        }
    }
}

impl Session {
    /// The login ended and the codeunit's own code follows.
    pub fn begin_setup_moves(&mut self) {
        self.events.setup_moves.own_asks = self.hub_disabled;
    }

    /// The session asked for the setup of `table`; `marks` are those the ask made.
    pub(crate) fn note_setup_asked(&mut self, table: usize, marks: HitBits) {
        let rollbacks = self.rollbacks;
        let moves = &mut self.events.setup_moves;
        if moves.own_asks && !self.background_session {
            moves.known.insert(table, Known::Asked { marks, rollbacks });
        } else {
            moves.known.remove(&table);
        }
    }

    /// The setups the next codeunit's session takes, each with every mark of its ask: this session's tests keep those, a
    /// later one only takes the answer. The session keeps the setups too: its end may still ask whether a write raises an
    /// event.
    pub(crate) fn global_setups_to_move(&self) -> MovedSetups {
        let moves = &self.events.setup_moves;
        if moves.bound || self.setup_subscriber_live() {
            return MovedSetups::new();
        }
        let committed = |at: u64| at == self.rollbacks && !self.writes_pending();
        (moves.known.iter())
            .filter_map(|(table, known)| {
                let mut setup = self.events.global_setups.get(table)?.clone();
                match *known {
                    Known::Asked { marks, rollbacks } if committed(rollbacks) => setup.held.add_marks(marks),
                    Known::Asked { .. } => return None,
                    Known::Waiting { .. } | Known::Taken => {}
                }
                Some((*table, setup))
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
        for (table, mut first) in moved {
            let own = self.events.global_setups.remove(&table);
            if let Some(own) = &own {
                first.held.add_marks(own.held.marks());
            }
            self.events.global_setups.insert(table, first);
            self.events.setup_moves.known.insert(table, Known::Waiting { own });
        }
    }

    /// An instance of codeunit `object` was bound or unbound. When it subscribes to the setup, no setup moves on, and the next
    /// write of a table whose moved answer no write took yet finds the session as its login left it.
    pub(crate) fn binding_ends_setup_moves(&mut self, object: usize) {
        if !self.subscribes_to_setup(object) {
            return;
        }
        self.events.setup_moves.bound = true;
        for (table, known) in std::mem::take(&mut self.events.setup_moves.known) {
            if let Known::Waiting { own } = known {
                self.events.global_setups.remove(&table);
                self.events.global_setups.extend(own.map(|own| (table, own)));
            }
        }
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
