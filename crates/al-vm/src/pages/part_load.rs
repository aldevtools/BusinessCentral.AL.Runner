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

/// An action reads a second page downward, after those above, in these measured shapes only (corpus PR 3222 cells `Down_1`,
/// `Down_5`, `Down_6`, `HXWV_1_0_50_20`). `counted`: the rows the client counted above the line. `above`: the rows the load
/// reads above it. `down`: the rows read from it downward, the line included. With 1, 4 and 5 counted it reads it for any
/// number of rows downward, with 2 for up to 22 rows below the line and with 3 for up to 21 (cells `HXWV_2_0_50_22`,
/// `HXWV_3_0_50_21`), with more counted not at all. With fewer than a page and one row above the line nothing is measured, and it
/// reads one page.
fn reads_page_down(counted: usize, above: usize, down: usize) -> bool {
    above > PAGE
        && match counted {
            1 | 4 | 5 => true,
            2 => down <= PAGE + 3,
            3 => down <= PAGE + 2,
            _ => false,
        }
}

/// No load reads more rows above the landed line.
const MOST_UP: usize = 3 * PAGE;

/// A move onto the blank line reads one more page upward when the client counts no more rows than this above that line:
/// measured for 1 to 20 rows above the landed line with 1 to 21 from it downward (corpus PR 3222 cells `Grid_D1` to `Grid_D21`;
/// `HXWV_17_0_50_4` reads, `HXWV_18_0_50_4` does not).
const COUNTED_AT_BLANK_LINE: usize = PAGE + 2;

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
        let end_shown = child.borrow().window.end_was_shown();
        // Such an action reads rows the client does not count: it goes on from the count it had (cells `HXS_20_0_200_50`,
        // `HXNS_19_0_200_14`).
        let counted_above = match after {
            LoadAfter::Action { above } if end_shown && above > 0 => Some(above),
            _ => None,
        };
        let mut below = self.rows_from(probe, 1, 2 * PAGE + 1)?;
        let more_below = exceeds_a_load(below.len());
        below.truncate(2 * PAGE);
        let pages_up = PagesUp::of(after, end_shown, below.len());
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
        let reach_down = if reads_page_down(counted_above.unwrap_or(0), at, below.len()) {
            2 * PAGE
        } else {
            PAGE
        };
        below.truncate(reach_down);
        let shows_end = below.len() < reach_down;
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

    /// The client reaches the blank line of a part that was read again, by the test's Next or on the way of its Last: one more
    /// page is read above the top row held, that row first, when the client counts at most [`COUNTED_AT_BLANK_LINE`] rows above
    /// the blank line (`c0 r121..101` after `r201..161 r201 r161..121 r201 c201`, cell `W_9_0_D1_A50`; Last: `HXLWV_9_0_50_4`).
    /// The next move there reads nothing (cell `HXWPWV_9_0_90_4`).
    pub(super) fn read_page_at_blank_line(&mut self, st: &St) -> Result<(), Signal> {
        if !std::mem::take(&mut st.borrow_mut().window.page_above_open) {
            return Ok(());
        }
        let (top, last, held) = {
            let s = st.borrow();
            let Some((top, last)) = s.window.first().zip(s.window.last()) else {
                return Ok(());
            };
            (
                top.stored.clone(),
                last.stored.clone(),
                s.window.counted_above(s.window.len()),
            )
        };
        if held > COUNTED_AT_BLANK_LINE {
            return Ok(());
        }
        // The row after the last one held comes second here.
        let unread = self.rows_around(st, last, 1, COUNTED_AT_BLANK_LINE + 2 - held)?.len() - 1;
        if held + unread > COUNTED_AT_BLANK_LINE {
            return Ok(());
        }
        let rec = self.page_rec(st);
        let (blank, blank_xrec) = (rec.borrow().fields.clone(), self.page_xrec_fields(st));
        let mut read = Vec::new();
        for row in self.rows_around(st, top, -1, PAGE + 1)? {
            read.push(self.read_refilled_row(st, &rec, &row)?);
        }
        rec.borrow_mut().fields = blank;
        self.set_xrec_fields(st, blank_xrec);
        self.populate_expressions(st)?;
        read.remove(0);
        read.reverse();
        st.borrow_mut().window.put_above(read);
        Ok(())
    }

    /// Up to `limit` rows of the view of `st` from `row` on, that row first.
    fn rows_around(&mut self, st: &St, row: Vec<Value>, step: i32, limit: usize) -> Result<Vec<Vec<Value>>, Signal> {
        let probe = Rc::new(RefCell::new(self.page_rec(st).borrow().working_copy()));
        probe.borrow_mut().fields = row.into();
        self.rows_from(&probe, step, limit)
    }

    /// Fills the rows from the one a move landed on. The client reads on from the rows it holds, so in a part the cells hold it
    /// goes on counting from the top row it had (cells `L_20_0_D5_A50`, `B_50_50_D5_A50`, `HLHX_20_40_200_4`).
    pub(super) fn fill_from_landed_row(&mut self, st: &St) -> Result<(), Signal> {
        let held = if self.is_part_the_cells_hold(st) {
            let s = st.borrow();
            s.window.first().map(|w| (w.key.clone(), s.window.counted_above(0)))
        } else {
            None
        };
        self.populate_window(st)?;
        if let Some((top, counted)) = held {
            let counted = self.counted_after_fill(st, &top, counted)?;
            st.borrow_mut().window.keep_count_above(0, counted);
        }
        Ok(())
    }

    /// The rows the client counts above the first row held now, when it counted `counted` above the row `top`. More than
    /// [`MOST_UP`] make no difference.
    fn counted_after_fill(&mut self, st: &St, top: &[Value], counted: usize) -> Result<usize, Signal> {
        let (first, at) = {
            let s = st.borrow();
            (s.window.first().map(|w| w.stored.clone()), s.window.at(top))
        };
        let Some(first) = first else {
            return Ok(0);
        };
        if let Some(at) = at {
            return Ok(counted.saturating_sub(at));
        }
        let above = self.rows_around(st, first, -1, MOST_UP + 1)?;
        let probe = Rc::new(RefCell::new(self.page_rec(st).borrow().working_copy()));
        for (rows, row) in above.iter().enumerate() {
            probe.borrow_mut().fields = row.clone().into();
            if Self::same_key(&self.row_key(&probe)?, top) {
                return Ok(counted + rows);
            }
        }
        // The top row is further up, or the move went up past it: BC then finds the line from the start of the view and counts
        // every row above it (HLHX_50_50_200_4 reads `r701..661 r701 r661..581`; the same with 59, 60, 61 and 100 rows above).
        Ok(above.len() - 1)
    }

    /// `Last` of the test reads a part to the end of its view, also when it held the last row already (`r218 c0 r218 c218`,
    /// cell `B_50_9_D10_A50`).
    pub(super) fn last_shows_the_end(&mut self, st: &St) {
        if self.is_part_the_cells_hold(st) {
            st.borrow_mut().window.note_short_fill();
        }
    }

    /// Whether `st` is a part of [`Session::long_load_measured`].
    fn is_part_the_cells_hold(&self, st: &St) -> bool {
        let host = st.borrow().host.clone();
        host.and_then(|(host, control)| Some((host.upgrade()?, control)))
            .is_some_and(|(host, control)| self.long_load_measured(&host, control, st))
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
