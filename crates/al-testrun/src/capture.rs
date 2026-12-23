//! The capture of a test (`RunOptions::capture`): the records of the VM, with the places of the statements they name.

use crate::events::{CapturedAt, Loc};
use al_ir::Program;
use al_vm::{Captured, RecordEvents};

/// `captured` and `events` (writes, loads and transaction ends) with the file, line and column of every statement they name. `order` maps an app index of the program to
/// the caller's.
pub fn resolve(program: &Program, order: &[usize], captured: Captured, events: Option<RecordEvents>) -> CapturedAt {
    let mut ids: std::collections::BTreeSet<u32> = std::collections::BTreeSet::new();
    ids.extend(captured.values.iter().map(|v| v.statement));
    for l in &captured.loops {
        ids.insert(l.statement);
        ids.extend(l.iterations.iter().flatten().copied());
    }
    ids.extend(captured.messages.iter().filter_map(|m| m.statement));
    ids.extend(events.iter().flat_map(|e| &e.writes).filter_map(|w| w.statement));
    ids.extend(events.iter().flat_map(|e| &e.loads).filter_map(|l| l.statement));
    ids.extend(events.iter().flat_map(|e| &e.ends).filter_map(|t| t.statement));
    let locations = (ids.into_iter())
        .filter_map(|id| Some((id, Loc::of(program, order, id)?)))
        .collect();
    CapturedAt {
        captured,
        events,
        locations,
    }
}
