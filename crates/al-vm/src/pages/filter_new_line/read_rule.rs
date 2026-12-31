//! Which rows a page reads when it fills again after a filter on its header changed its view, or after an action. The one
//! owner of that rule: `Refresh::reads`, a pure function of the counts around the shown row. `read_rule_cells.tsv` holds
//! the combinations of counts measured on BC 28.5, on pages without OnAfterGetCurrRecord, with the reads BC made; the test
//! below runs all of them. `held` in that table is derived from the calls of the cell, not observed. Five refreshes after
//! two GoToKey calls read other rows and are not in the table: a caller keeps that shape away from this rule.
//!
//! The bounds of the further loads (`MOST_AFTER_FOR_SINGLE_LOADS` and the match in `further_loads_above`) come from those
//! cells alone; nothing else explains them.

/// The counts a refresh depends on. "Before" is the view the page leaves, around the row it stood on there.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) struct Refresh {
    /// Rows above the shown row in the new view.
    pub(super) above: usize,
    /// Rows after the shown row in the new view.
    pub(super) after: usize,
    /// Rows above the row the page stood on, in the view before.
    pub(super) above_before: usize,
    /// The page has held the last row of its view, at this refresh or an earlier one: fewer rows than one load followed its
    /// row. It stays so.
    pub(super) held: bool,
    /// `InsertAllowed` of the page.
    pub(super) can_insert: bool,
    /// Rows in one load.
    pub(super) load: usize,
}

/// The reads of a refresh, in order.
#[derive(Clone, Debug, PartialEq, Eq)]
pub(super) struct Reads {
    /// Places relative to the shown row: 0 is that row, -1 the one above it, 1 the one after it.
    pub(super) rows: Vec<isize>,
    /// The last load above began at the end of the rows and read that one row again. The server then stands on the shown row.
    pub(super) ends_on_one_row: bool,
}

/// The further loads above the first one.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Further {
    /// This many loads, each of one load of new rows.
    Single(usize),
    /// One load of up to two loads of new rows.
    Double,
}

/// Rows after the shown row up to which the further loads above are single ones (3 and 4 are both measured).
const MOST_AFTER_FOR_SINGLE_LOADS: usize = 3;

impl Refresh {
    /// `None`: a combination of counts no cell measures, where the answers on both sides of it differ.
    pub(super) fn reads(&self) -> Option<Reads> {
        // A page that cannot insert, or never held the last row of its view, reads one load above and none further down.
        let further = self.held && self.can_insert;
        let mut fill = Fill {
            rows: (0..=self.after.min(self.load - 1)).map(offset).collect(),
        };
        fill.back_to_shown_row();
        fill.rows.extend((1..=self.above.min(self.load)).map(|n| -offset(n)));
        let mut ends_on_one_row = false;
        if further && self.above > self.load {
            let (loads, new_rows) = match self.further_loads_above()? {
                Further::Single(loads) => (loads, self.load),
                Further::Double => (1, 2 * self.load),
            };
            let mut top = self.load;
            for _ in 0..loads {
                if top > self.above {
                    break;
                }
                let next = self.above.min(top + new_rows);
                fill.back_to_shown_row();
                fill.rows.extend((top..=next).map(|n| -offset(n)));
                ends_on_one_row = next == top;
                top += new_rows;
            }
        }
        if further && self.after >= self.load && self.loads_further_down()? {
            fill.back_to_shown_row();
            let last = self.after.min(2 * self.load - 1);
            fill.rows.extend((self.load - 1..=last).map(offset));
            ends_on_one_row = false;
        }
        Some(Reads {
            rows: fill.rows,
            ends_on_one_row,
        })
    }

    /// The loads above after a full first one.
    fn further_loads_above(&self) -> Option<Further> {
        let few_after = self.after <= MOST_AFTER_FOR_SINGLE_LOADS;
        Some(match self.above_before {
            0 => Further::Single(usize::from(few_after)),
            n if n >= self.load && few_after => Further::Single(2),
            n if n >= self.load => Further::Double,
            n if n + 2 >= self.load => Further::Single(if self.after == 0 { 2 } else { 1 }),
            // 16 and 17 rows of a load of 20: 15 and 18 are measured and differ.
            n if n + 4 >= self.load => return None,
            _ => Further::Single(1),
        })
    }

    /// Whether a load after the full first one runs: with up to 4 rows above, not with 10 or more.
    fn loads_further_down(&self) -> Option<bool> {
        match self.above {
            0..=4 => Some(true),
            5..=9 => None,
            _ => Some(false),
        }
    }
}

struct Fill {
    rows: Vec<isize>,
}

impl Fill {
    /// The server goes back to the shown row, which reads it when it stands on another one.
    fn back_to_shown_row(&mut self) {
        if self.rows.last() != Some(&0) {
            self.rows.push(0);
        }
    }
}

/// A count of rows as a place; a load never holds more rows than `isize` counts.
fn offset(rows: usize) -> isize {
    isize::try_from(rows).unwrap_or(isize::MAX)
}

#[cfg(test)]
mod tests {
    use super::*;

    /// `0..3 0 -20`: runs of places, both ends included, in either direction.
    fn places(text: &str) -> Vec<isize> {
        let place = |t: &str| t.parse::<isize>().expect("a place");
        let mut out = Vec::new();
        for run in text.split(' ') {
            match run.split_once("..") {
                None => out.push(place(run)),
                Some((from, to)) if place(from) <= place(to) => out.extend(place(from)..=place(to)),
                Some((from, to)) => out.extend((place(to)..=place(from)).rev()),
            }
        }
        out
    }

    #[test]
    fn every_measured_refresh_reads_the_rows_bc_read() {
        let mut wrong = Vec::new();
        let mut cells = 0;
        for line in include_str!("read_rule_cells.tsv").lines().skip(1) {
            let f: Vec<&str> = line.split('\t').collect();
            let count = |i: usize| f[i].parse::<usize>().expect("a count");
            let refresh = Refresh {
                above: count(0),
                after: count(1),
                above_before: count(2),
                held: f[3] == "held",
                can_insert: f[4] == "insert",
                load: 20,
            };
            cells += 1;
            if refresh.reads().map(|r| r.rows) != Some(places(f[6])) {
                wrong.push(line);
            }
        }
        assert_eq!(cells, 1760);
        assert!(wrong.is_empty(), "{} wrong:\n{}", wrong.len(), wrong.join("\n"));
    }

    #[test]
    fn counts_between_two_different_answers_have_no_rule() {
        let base = Refresh {
            above: 45,
            after: 0,
            above_before: 17,
            held: true,
            can_insert: true,
            load: 20,
        };
        assert_eq!(base.reads(), None);
        assert_eq!(
            Refresh {
                above_before: 16,
                ..base
            }
            .reads(),
            None
        );
        assert_eq!(
            Refresh {
                above: 7,
                after: 25,
                ..base
            }
            .reads(),
            None
        );
        // The page reads the same rows there whatever the unmeasured counts are.
        assert!(Refresh { held: false, ..base }.reads().is_some());
        assert!(Refresh { above: 20, ..base }.reads().is_some());
    }

    #[test]
    fn a_load_that_starts_at_the_end_of_the_rows_says_so() {
        let refresh = Refresh {
            above: 40,
            after: 0,
            above_before: 40,
            held: true,
            can_insert: true,
            load: 20,
        };
        let ends = |above| Refresh { above, ..refresh }.reads().map(|r| r.ends_on_one_row);
        assert_eq!([39, 40, 41].map(ends), [Some(false), Some(true), Some(false)]);
    }
}
