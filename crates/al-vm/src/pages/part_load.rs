//! The one load of a linked ListPart its host reads again: which rows of the view it reads around the line it lands on. Entry
//! points: [`Session::land_part`] (the line) and [`Session::load_part`] (the rows). `part_reload_landing.rs` says when a part lands.
//!
//! A load reads the landed line and the rows below it, [`load_size`] in all, then the rows above it, nearest first. A load with
//! few rows downward reads further upward in more pages ([`pages_up`]); each page after the first begins with the landed line and
//! the top row read so far, read again (`r200 r160` in `r200..208 r200..160 r200 r160..100 r200 r200 c200`, cell S_Below4_Above50
//! of corpus PR 3222). `refill.rs` runs the reads.

use super::*;
use al_builtins::record_op::RecordOp;

/// What made the part load: the two read differently far upward.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum LoadAfter {
    /// An action of the host that ended well.
    Action,
    /// A move of the host to another record.
    HostMove,
}

/// The rows one load reads, in view order.
pub(super) struct PartLoad {
    pub(super) rows: Vec<Vec<Value>>,
    /// The landed line among them.
    pub(super) at: usize,
    /// How many rows each page above the landed line holds at most.
    pub(super) pages_up: &'static [usize],
    /// The view has rows above the ones the load reads.
    pub(super) more_above: bool,
    /// The view goes on past one page above the landed line, or from that line downward.
    pub(super) long: bool,
}

const PAGE: usize = load_size();

/// A load goes on upward until it holds this many rows.
const ENOUGH: usize = PAGE + 5;

/// The pages a load reads above the landed line, `down` rows read from that line downward (corpus PR 3222).
///
/// Every load reads one page, and a second one when it holds fewer than [`ENOUGH`] rows by then. That is all after a move of the
/// host (cells `H_D*`, `H_Old*`). An action reads on to three pages above the line when the reads of the part before it had
/// shown the end of its view (`end_shown`), and one page when they had not (cells `S_*`, `X_*`, `W_*`). Not served: BC reads
/// fewer pages when the part had loaded at most one page before the action, or stood on its first row (`W_9_0_D5_A50`,
/// `W_0_9_D5_A50`, issue 12904).
fn pages_up(after: LoadAfter, end_shown: bool, down: usize) -> &'static [usize] {
    match (after, down + PAGE < ENOUGH) {
        (LoadAfter::HostMove, true) => &[PAGE, PAGE],
        (LoadAfter::HostMove, false) => &[PAGE],
        (LoadAfter::Action, _) if !end_shown => &[PAGE],
        (LoadAfter::Action, true) => &[PAGE, PAGE, PAGE],
        (LoadAfter::Action, false) => &[PAGE, 2 * PAGE],
    }
}

/// Whether a page after the first begins once `read` rows above the landed line were read.
pub(super) fn page_begins(pages_up: &[usize], read: usize) -> bool {
    let mut end = 0;
    pages_up.iter().any(|page| {
        end += page;
        end == read
    })
}

impl Session {
    /// Puts `probe`, which holds the key a part held, on the line the part shows in the view of `probe`: that line, else the next,
    /// else the last. `false`: the view is empty.
    pub(super) fn land_part(&mut self, probe: &Rec) -> Result<bool, Signal> {
        self.finds(probe, "=><")
    }

    pub(super) fn finds(&mut self, probe: &Rec, which: &str) -> Result<bool, Signal> {
        self.ret_used = true;
        let found = self.record_op(RecordOp::Find, probe, &mut [Value::Text(which.into())])?;
        Ok(matches!(found, Value::Boolean(true)))
    }

    /// The rows part `child` of `host` reads around the line `probe` landed on. `None`: the view needs more than one page in a
    /// direction and the cells do not hold such a part, so main's answer stays.
    pub(super) fn load_part(
        &mut self,
        host: &St,
        control: usize,
        child: &St,
        probe: &Rec,
        after: LoadAfter,
    ) -> Result<Option<PartLoad>, Signal> {
        let mut below = self.rows_from(probe, 1, PAGE + 1)?;
        let more_below = exceeds_a_load(below.len());
        below.truncate(PAGE);
        let end_shown = child.borrow().window.end_was_shown();
        let pages = pages_up(after, end_shown, below.len());
        let reach: usize = pages.iter().sum();
        // The landed line comes first here; one row more than the load reads tells whether the view goes on.
        let mut rows = self.rows_from(probe, -1, reach + 2)?;
        let more_above = rows.len() > reach + 1;
        let long = more_below || exceeds_a_load(rows.len() - 1);
        if long && !self.long_load_measured(host, control, child) {
            return Ok(None);
        }
        rows.truncate(reach + 1);
        let at = rows.len() - 1;
        rows.reverse();
        rows.extend(below.into_iter().skip(1));
        Ok(Some(PartLoad {
            rows,
            at,
            pages_up: pages,
            more_above,
            long,
        }))
    }

    /// The part whose loads of more than one page the cells of corpus PR 3222 hold: both row triggers, in the primary key
    /// ascending, shown by one `field()` of its link alone, on a host open for edit.
    pub(super) fn long_load_measured(&self, host: &St, control: usize, child: &St) -> bool {
        let engine = self.engine();
        let one_entry =
            (page_of(&engine, host).controls[control].part_link.as_ref()).is_some_and(|l| l.entries.len() == 1);
        one_entry
            && self.link_by_fields_only(host, control)
            && self.part_without_view(child)
            && self.declares(child, "onaftergetrecord")
            && self.declares(child, "onaftergetcurrrecord")
            && host.borrow().mode == PageMode::Edit
    }

    /// Whether a load around the line `child` stands on needs more than one page in a direction and is not one the cells hold
    /// ([`Session::long_load_measured`]): main's answer stays for it.
    pub(super) fn part_load_unmeasured(&mut self, host: &St, control: usize, child: &St) -> Result<bool, Signal> {
        Ok(!self.long_load_measured(host, control, child) && self.part_needs_a_further_load(child)?)
    }

    /// Whether the view of `child` goes on past one page above its line, or from its line downward.
    pub(super) fn part_needs_a_further_load(&mut self, child: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(child);
        let above = self.rows_from(&rec, -1, PAGE + 2)?.len() - 1;
        let from_line = self.rows_from(&rec, 1, PAGE + 1)?.len();
        Ok(exceeds_a_load(above) || exceeds_a_load(from_line))
    }
}
