//! What the server's data cache can hold of each table ([`super::server_cache`]) while the store is followed
//! ([`MemStore::follow_first_reads`]). A call of a record method says what it was when it ends ([`MemStore::server_call_ends`]);
//! an access outside of one, or one a call does not explain, is of no measured kind. The one caller is al-vm `started_open.rs`.

use super::key::Key;
use super::server_cache::{Answer, Cached, Read, Write};
use super::{MemStore, Slot};
use crate::TableDef;
use al_builtins::value::Value;
use std::cell::RefCell;
use std::collections::BTreeMap;

#[derive(Debug, Default)]
pub(super) struct FirstReads {
    tables: RefCell<BTreeMap<u32, Table>>,
}

#[derive(Debug)]
struct Table {
    cached: Cached<Key>,
    /// It took its first row while the store is followed.
    first_row: bool,
    /// It was written since the last commit.
    pending: bool,
    /// The record method that runs on it now.
    call: Option<Call>,
}

#[derive(Debug, Default, Clone, Copy)]
struct Call {
    touched: bool,
    /// Another record method reached the table inside it.
    nested: bool,
}

/// A call of a record method on a table ([`MemStore::server_call_begins`]).
#[derive(Debug)]
#[must_use]
pub struct ServerCall {
    outer: Option<Call>,
}

/// What a call of a record method was.
#[derive(Debug)]
pub enum Reached {
    Read(Read<Vec<Value>>),
    /// A read of a table every session of the server reads, and whether the run has one test codeunit ([`Cached::answers_shared`]).
    SharedRead(Read<Vec<Value>>, bool),
    /// A read of a table the server computes (`true`: no database is asked) or never holds in its cache.
    Answered(bool),
    /// The `Next` of a FindSet ([`Read::filters`]), and whether no row was left.
    Next {
        filters: String,
        end: bool,
    },
    /// A write of one row.
    Write(Write<Vec<Value>>),
    OtherRead,
    OtherWrite,
    /// A method that reads nothing by itself.
    Nothing,
}

impl Default for Table {
    fn default() -> Self {
        Table {
            cached: Cached::new(false),
            first_row: false,
            pending: false,
            call: None,
        }
    }
}

impl FirstReads {
    /// An access to `object`, or to every table.
    pub(super) fn accessed(&self, object: Option<u32>) {
        let mut tables = self.tables.borrow_mut();
        let reach = |table: &mut Table| match &mut table.call {
            Some(call) => call.touched = true,
            None => {
                table.cached.unexplained();
            }
        };
        match object {
            Some(object) => reach(tables.entry(object).or_default()),
            None => tables.values_mut().for_each(reach),
        }
    }

    pub(super) fn committed(&self) {
        self.tables.borrow_mut().values_mut().for_each(|t| t.pending = false);
    }

    /// What a rollback of a write leaves in the cache has no cell.
    pub(super) fn rolled_back(&self) {
        for table in self.tables.borrow_mut().values_mut().filter(|t| t.pending) {
            table.pending = false;
            table.cached.unexplained();
        }
    }

    /// The rows were put back to those of another time.
    pub(super) fn restored(&self) {
        self.tables
            .borrow_mut()
            .values_mut()
            .for_each(|t| t.cached.unexplained());
    }
}

impl MemStore {
    /// Follows the reads of every table from now on (`on`), or of none. Shared by the clones made after it.
    pub fn follow_first_reads(&mut self, on: bool) {
        self.first_reads = on.then(Default::default);
    }

    /// A record method on `object` begins. `None`: not followed.
    pub fn server_call_begins(&self, object: u32) -> Option<ServerCall> {
        let mut tables = self.first_reads.as_ref()?.tables.borrow_mut();
        let outer = tables.entry(object).or_default().call.replace(Call::default());
        Some(ServerCall { outer })
    }

    /// The record method on `t` ended. Whether the cache answered it: no write and no method without a read asks it.
    pub fn server_call_ends(&self, t: &TableDef, call: ServerCall, was: Reached) -> Answer {
        let Some(f) = &self.first_reads else {
            return Answer::NotMeasured;
        };
        let mut tables = f.tables.borrow_mut();
        let table = tables.entry(t.object).or_default();
        let ended = table.call.take().unwrap_or_default();
        let was = match was {
            Reached::Nothing if ended.touched => Reached::OtherRead,
            was => was,
        };
        let inside = ended.touched || !matches!(was, Reached::Nothing);
        table.call = call.outer.map(|o| Call {
            touched: o.touched || inside,
            nested: o.nested || inside,
        });
        let key = |pk| Key::of(t, pk);
        let write = matches!(was, Reached::Write(_) | Reached::OtherWrite);
        let read = matches!(was, Reached::Read(_) | Reached::SharedRead(..) | Reached::Next { .. });
        let read_of_pending = table.pending && read;
        table.pending |= write;
        if ended.nested || read_of_pending || matches!(was, Reached::OtherWrite) {
            table.cached.unexplained();
            return Answer::NotMeasured;
        }
        match was {
            Reached::Read(read) => {
                let read = read.with_key(key);
                let answer = table.cached.answers(&read);
                table.cached.note(read);
                answer
            }
            Reached::SharedRead(read, alone) => {
                let read = read.with_key(key);
                let answer = table.cached.answers_shared(&read, alone);
                table.cached.note(read);
                answer
            }
            Reached::Answered(answered) => Answer::Known(answered),
            Reached::OtherRead => {
                table.cached.other_read();
                Answer::NotMeasured
            }
            Reached::Next { filters, end } => {
                table.cached.next(&filters, end);
                Answer::Known(true)
            }
            Reached::Write(write) => {
                table.cached.written(&write.with_key(key));
                Answer::Known(true)
            }
            Reached::OtherWrite | Reached::Nothing => Answer::Known(true),
        }
    }

    /// Another subscriber of the company open starts.
    pub fn server_subscriber_starts(&self) {
        if let Some(f) = &self.first_reads {
            f.tables
                .borrow_mut()
                .values_mut()
                .for_each(|t| t.cached.subscriber_starts());
        }
    }

    /// Whether an insert into `slot` now would be the first row a followed store sees of the table, in any company.
    pub(super) fn takes_first_row(&self, slot: &Slot) -> bool {
        let object = slot.1;
        let held = |s: &Slot| s.1 == object;
        self.first_reads
            .as_ref()
            .is_some_and(|f| !f.tables.borrow().get(&object).is_some_and(|t| t.first_row))
            && !self.versions.contains_key(slot)
            && !self.versions.keys().any(held)
            && !self.written_stamps.contains_key(&object)
            && !self.holds_rows(object)
    }

    /// The table took its first row, `key`. What the call that wrote it read before it was made of no row too.
    pub(super) fn first_row_taken(&self, object: u32, key: Key) {
        if let Some(f) = &self.first_reads {
            let mut tables = f.tables.borrow_mut();
            let table = tables.entry(object).or_default();
            table.first_row = true;
            table.pending = true;
            table.cached.first_row(key);
            table.call = table.call.map(|_| Call::default());
        }
    }
}
