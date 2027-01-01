//! The one load of a linked ListPart its host reads again: which rows of the view it reads around the line it lands on. Entry
//! points: [`Session::land_part`] (the line) and [`Session::load_part`] (the rows). `part_reload_landing.rs` says when a part lands.
//!
//! A load reads the landed line and the rows below it, [`load_size`] in all, then the rows above it, nearest first. Some loads
//! read further upward in more pages ([`PagesUp`]); each page after the first begins with the landed line and
//! the top row read so far, read again (`r200 r160` in `r200..208 r200..160 r200 r160..100 r200 r200 c200`, cell S_Below4_Above50
//! of corpus PR 3222). `refill.rs` runs the reads.

use super::*;
use al_builtins::record_op::RecordOp;

/// What made the part load: the two read differently far upward.
#[derive(Clone, Copy, PartialEq, Eq)]
pub(super) enum LoadAfter {
    /// An action of the host that ended well. `above`: the rows the client counted above the line the part stood on.
    Action { above: usize },
    /// A move of the host to another record.
    HostMove,
}

/// The rows one load reads, in view order.
pub(super) struct PartLoad {
    pub(super) rows: Vec<Vec<Value>>,
    /// The landed line among them.
    pub(super) at: usize,
    pub(super) pages_up: PagesUp,
    /// The view has rows above the ones the load reads.
    pub(super) more_above: bool,
    /// The rows the client goes on counting above the landed line. `None`: those the load reads.
    pub(super) counted_above: Option<usize>,
    /// Fewer rows than a page go downward from the landed line: the load shows the end of the view (cells `H2S_50_50_200_4`,
    /// `HXKS_50_50_200_4`).
    pub(super) shows_end: bool,
    /// The view goes on past one page above the landed line, or from that line downward.
    pub(super) long: bool,
}

const PAGE: usize = load_size();

/// The rows from the landed line downward that a load wants: with fewer it reads further upward.
const WANTED_DOWN: usize = 5;

/// No load reads more rows above the landed line.
const MOST_UP: usize = 3 * PAGE;

/// How many rows each page above the landed line holds at most; 0: no such page.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub(super) struct PagesUp([usize; 3]);

impl PagesUp {
    /// The pages a load reads above the landed line, `down` rows read from that line downward (corpus PR 3222).
    ///
    /// Every load reads one page. That is all until some read of the part has shown the end of a view (`end_shown`, also an
    /// earlier view: cells `H2S_9_0_200_50`, `H2S_50_50_200_0`). Then it reads a second page when it has fewer than
    /// [`WANTED_DOWN`] rows downward. An action wants as many rows above those of the first page as the client counted above the
    /// line, one more, and the ones missing downward, in one page of whole loads; it wants none when the part stood on its first
    /// row (cells `W_9_0_D5_A50`, `W_0_9_D5_A50`, `HX_19_0_200_4`, `HX_150_0_200_4`).
    fn of(after: LoadAfter, end_shown: bool, down: usize) -> Self {
        if !end_shown {
            return Self([PAGE, 0, 0]);
        }
        let second = if down < WANTED_DOWN { PAGE } else { 0 };
        let third = match after {
            LoadAfter::Action { above } if above > 0 => {
                let wanted = above + WANTED_DOWN.saturating_sub(down).max(1);
                let page = wanted.saturating_sub(second).next_multiple_of(PAGE);
                page.min(MOST_UP - PAGE - second)
            }
            _ => 0,
        };
        Self([PAGE, second, third])
    }

    fn rows(self) -> usize {
        self.0.iter().sum()
    }

    /// Whether a page after the first begins once `read` rows above the landed line were read.
    pub(super) fn begins_at(self, read: usize) -> bool {
        let [first, second, _] = self.0;
        read == first || read == first + second
    }

    /// Whether the third page finds no row in a view with `above` rows above the landed line. It then reads that line and the
    /// top row all the same (cell `X_D1_A40`). A second page that finds none reads nothing (cell `H_D1_A20`).
    pub(super) fn third_finds_nothing(self, above: usize) -> bool {
        let [first, second, third] = self.0;
        second > 0 && third > 0 && above == first + second
    }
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
        let pages_up = PagesUp::of(after, end_shown, below.len());
        // Such an action reads rows the client does not count: it goes on from the count it had (cells `HXS_20_0_200_50`,
        // `HXNS_19_0_200_14`).
        let counted_above = match after {
            LoadAfter::Action { above } if end_shown && above > 0 => Some(above),
            _ => None,
        };
        let reach = pages_up.rows();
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
        let shows_end = below.len() < PAGE;
        rows.extend(below.into_iter().skip(1));
        Ok(Some(PartLoad {
            rows,
            at,
            pages_up,
            more_above,
            counted_above,
            shows_end,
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
