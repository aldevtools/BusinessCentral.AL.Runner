//! Which rows a page reads when it fills again after a filter on its header changed its view, or after an action. The one
//! owner of that rule: `Refresh::reads`, a pure function of the counts around the shown row. `read_rule_cells.tsv` holds
//! the combinations of counts measured on BC 28.5, on pages without OnAfterGetCurrRecord, with the reads BC made; the test
//! below runs all of them. `held` in that table is derived from the calls of the cell, not observed. An action repeats the
//! count above of the filter before it (`count_above_at_action`).
//!
//! The bounds of the further loads come from cells alone; nothing else explains them.

/// The counts a refresh depends on. "Before" is the view the page leaves, around the row it stood on there.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) struct Refresh {
    /// Rows above the shown row in the new view.
    pub(super) above: usize,
    /// Rows after the shown row in the new view.
    pub(super) after: usize,
    /// Rows above the row the page stood on, in the view before.
    pub(super) above_before: usize,
    /// A read has shown the page the end of the view, before this refresh: a load that ends short, or a full load in a fill
    /// that ends on the last row; never a full load after the fill (a GoToKey), also when its last row is the last. It stays
    /// so (cells `Rn.Z0.K.41.0`, `Rn.H95-40.K.100`, `Rn.H100-60.K.100`).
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
/// Rows above the shown row up to which a load goes down after the full first one.
const MOST_ABOVE_FOR_A_LOAD_DOWN: usize = 5;

/// The count above that an action repeats: the one of the filter before it when that was 1 to 19, else a full load. BC
/// shows this also after a filter from the first row (a count of 0): the action then reads more than the filter did (cell
/// `Rn.S0.K.41.3`).
pub(super) fn count_above_at_action(of_filter: Option<usize>, load: usize) -> usize {
    of_filter.filter(|n| (1..load).contains(n)).unwrap_or(load)
}

impl Refresh {
    pub(super) fn reads(&self) -> Reads {
        // A page that cannot insert, or never read the last row of its view, reads one load above and none further down.
        let further = self.held && self.can_insert;
        let mut fill = Fill {
            rows: (0..=self.after.min(self.load - 1)).map(offset).collect(),
        };
        fill.back_to_shown_row();
        fill.rows.extend((1..=self.above.min(self.load)).map(|n| -offset(n)));
        let mut ends_on_one_row = false;
        if further && self.above > self.load {
            let (loads, new_rows) = match self.further_loads_above() {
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
        // Cells `Rn.Y0.K.5.20` (the load runs) and `Rn.Y0.K.6.20` (it does not).
        if further && self.after >= self.load && self.above <= MOST_ABOVE_FOR_A_LOAD_DOWN {
            fill.back_to_shown_row();
            let last = self.after.min(2 * self.load - 1);
            fill.rows.extend((self.load - 1..=last).map(offset));
            ends_on_one_row = false;
        }
        Reads {
            rows: fill.rows,
            ends_on_one_row,
        }
    }

    /// The loads above after a full first one.
    fn further_loads_above(&self) -> Further {
        let few_after = self.after <= MOST_AFTER_FOR_SINGLE_LOADS;
        let above = self.above_before;
        match above {
            0 => Further::Single(usize::from(few_after)),
            n if n >= self.load && few_after => Further::Single(2),
            n if n >= self.load => Further::Double,
            // Cells `Rn.X16.K.41.0` (one), `Rn.X17.K.41.0` (two), `Rn.X17.K.41.1` (one), `Rn.X18.K.41.1` (two),
            // `Rn.X18.K.41.3` (one).
            n if (self.after == 0 && n + 3 >= self.load) || (self.after == 1 && n + 2 >= self.load) => {
                Further::Single(2)
            }
            _ => Further::Single(1),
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
            if refresh.reads().rows != places(f[6]) {
                wrong.push(line);
            }
        }
        assert_eq!(cells, 1760);
        assert!(wrong.is_empty(), "{} wrong:\n{}", wrong.len(), wrong.join("\n"));
    }

    /// The cells `Rn.X16.K.41.0`, `Rn.X17.K.41.0`, `Rn.X17.K.41.1`, `Rn.X18.K.41.1` and `Rn.X18.K.41.3`: how many rows
    /// above the first load the further loads reach.
    #[test]
    fn the_count_above_before_decides_one_or_two_further_loads() {
        let furthest = |above_before, after| {
            let refresh = Refresh {
                above: 61,
                after,
                above_before,
                held: true,
                can_insert: true,
                load: 20,
            };
            refresh.reads().rows.into_iter().min()
        };
        let cells = [(16, 0), (17, 0), (17, 1), (18, 1), (18, 3)];
        assert_eq!(cells.map(|(n, b)| furthest(n, b)), [-40, -60, -40, -60, -40].map(Some));
    }

    #[test]
    fn an_action_repeats_the_count_of_the_filter_only_from_one_to_nineteen() {
        let counts = [None, Some(0), Some(1), Some(19), Some(20)];
        assert_eq!(counts.map(|n| count_above_at_action(n, 20)), [20, 20, 1, 19, 20]);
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
        let ends = |above| Refresh { above, ..refresh }.reads().ends_on_one_row;
        assert_eq!([39, 40, 41].map(ends), [false, true, false]);
    }
}
