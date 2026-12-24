//! The lines the client holds of a ListPart whose link is not applied (`no_row.rs`), and the line the test stands on. One pure
//! state, one function per step. No line comes from the table: a line is blank, or the test typed it.
//!
//! - The part opens on one blank line. `New()` puts one below the line the test stands on; `Next()` on the last line and `Last()`
//!   put one at the end.
//! - A page whose OnAfterGetCurrRecord runs (`rereads`: its own trigger, also an empty one, a page extension's or a subscriber)
//!   does not find a typed line again: the line is gone, and the client reads the line above it, at the top the next one.
//!   Without the trigger the line stays and shows what was typed.
//! - Every line read is one run of OnNewRecord and OnAfterGetCurrRecord (`Moved::runs`), but not a typed line shown again.
//! - The caller saves the typed line before a step ([`HeldLines::saved`]), unless [`HeldLines::stays`] answers without a save.
//!   A line that cannot be saved stays and the step answers No.
//!
//! Cells: the probe of corpus PR 2615; `held_lines_cells.txt` holds one or more for each branch.

/// A line of the part.
#[derive(Clone, Debug, PartialEq, Eq)]
enum Line<R> {
    Blank,
    /// The row the test typed, as it was saved.
    Typed(R),
}

impl<R> Line<R> {
    fn is_typed(&self) -> bool {
        matches!(self, Line::Typed(_))
    }
}

/// How the test came onto its line.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Reached {
    /// The client read it: the first line, or a typed line shown again.
    Read,
    /// The client read it: a blank line below the first one.
    Below,
    /// `New()` started it.
    Started,
    /// `Last()` read it as a blank line after CurrPage.Update (see `last`).
    LastAfterUpdate,
    /// GoToKey found no line and read it in the place of the typed line the test stood on, which is gone.
    Replaces,
}

/// A step the test takes. GoToKey is [`HeldLines::go_to_key`].
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(in crate::pages) enum Step {
    First,
    Previous,
    Next,
    Last,
}

/// What a step did: its answer and how many lines were read.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(in crate::pages) struct Moved {
    pub(in crate::pages) answer: bool,
    pub(in crate::pages) runs: usize,
}

impl Moved {
    fn new(answer: bool, runs: usize) -> Moved {
        Moved { answer, runs }
    }
}

#[derive(Clone, Debug)]
pub(crate) struct HeldLines<R> {
    lines: Vec<Line<R>>,
    at: usize,
    reached: Reached,
    /// CurrPage.Update made the opened line: a field typed on it without a key waits for the next step.
    updated: bool,
}

impl<R> HeldLines<R> {
    /// The part as it opens, or as CurrPage.Update (`updated`) opens it again.
    pub(in crate::pages) fn open(updated: bool) -> Self {
        HeldLines {
            lines: vec![Line::Blank],
            at: 0,
            reached: Reached::Read,
            updated,
        }
    }

    /// The row of the line the test stands on; `None` for a blank one.
    pub(in crate::pages) fn row(&self) -> Option<&R> {
        match &self.lines[self.at] {
            Line::Typed(row) => Some(row),
            Line::Blank => None,
        }
    }

    /// The line the test stands on was saved as `row`.
    pub(in crate::pages) fn saved(&mut self, row: R) {
        self.lines[self.at] = Line::Typed(row);
    }

    /// Whether the untouched line is stored at once when the test types a field outside the key on it.
    pub(in crate::pages) fn stored_at_first_field(&self) -> bool {
        self.reached == Reached::Read && !self.updated
    }

    /// Whether a line that has its key waits for the next step also when the test types a field outside the key on it
    /// (`KL_UpdKyLastKzSet`, `T_KL_KyKeyM1KzSet`). Any other line, also the one `New()` started, is stored at that second
    /// control (`RL_03Q6_E`).
    pub(in crate::pages) fn waits_for_a_step(&self) -> bool {
        matches!(self.reached, Reached::Replaces | Reached::LastAfterUpdate)
    }

    /// Whether the test stands on the first line.
    pub(in crate::pages) fn on_first_line(&self) -> bool {
        self.at == 0
    }

    /// Whether the line stands below a line the test typed and left with Next().
    pub(in crate::pages) fn below_typed_line(&self) -> bool {
        self.reached == Reached::Below && self.at > 0 && self.lines[self.at - 1].is_typed()
    }

    /// The answer of a step that leaves the line as it is and saves nothing. `typed`: a value was typed on it.
    pub(in crate::pages) fn stays(&self, step: Step, typed: bool) -> Option<bool> {
        match step {
            Step::First if self.at == 0 => Some(self.row().is_some()),
            Step::Previous if self.at == 0 => Some(false),
            Step::Next if !typed && self.row().is_none() => Some(false),
            _ => None,
        }
    }

    /// `New()`, after the save.
    pub(in crate::pages) fn start_line(&mut self) {
        self.lines.insert(self.at + 1, Line::Blank);
        self.land(self.at + 1, Reached::Started);
    }

    /// `step`, after the save. `rereads`: the page's OnAfterGetCurrRecord runs.
    pub(in crate::pages) fn step(&mut self, step: Step, rereads: bool) -> Moved {
        match step {
            Step::First => {
                let runs = self.read(0, rereads);
                Moved::new(self.row().is_some(), runs)
            }
            Step::Previous => Moved::new(true, self.read(self.at.saturating_sub(1), rereads)),
            Step::Next => Moved::new(true, self.next(rereads)),
            Step::Last => self.last(rereads),
        }
    }

    /// From a new blank line at the end up to the last typed line; without one to the first line.
    fn last(&mut self, rereads: bool) -> Moved {
        self.lines.push(Line::Blank);
        let shown = self.lines.iter().rposition(Line::is_typed).filter(|_| !rereads);
        let mut runs = self.lines.len() - shown.map_or(0, |at| at + 1);
        if rereads {
            // The top line is read once more when the typed line there is gone.
            runs += usize::from(self.lines[0].is_typed());
            self.lines.retain(|line| !line.is_typed());
        }
        // After CurrPage.Update such a line is not stored at once (`KL_UpdKyLastKzSet`).
        let reached = if self.updated {
            Reached::LastAfterUpdate
        } else {
            Reached::Read
        };
        self.land(shown.unwrap_or(0), reached);
        Moved::new(shown.is_some(), runs)
    }

    /// The answer of GoToKey that leaves the line as it is and saves nothing: the opened line has the key already, or is blank
    /// and untouched. `has_key`: the line, as it is now, has the wanted key. `blank_key`: the wanted key is the blank one.
    pub(in crate::pages) fn go_to_key_stays(&self, typed: bool, has_key: bool, blank_key: bool) -> Option<bool> {
        let typed = typed || self.row().is_some();
        if self.at != 0 {
            None
        } else if has_key && (typed || blank_key) {
            Some(true)
        } else if !typed {
            Some(false)
        } else {
            None
        }
    }

    /// GoToKey, after the save: First, compare, Next, compare, until Next answers No. Without a hit the part goes back to the line
    /// it stood on, where the client knows it: it read the line, or the test typed a field outside the key after the key (`keyed`).
    /// `has_key`: a typed row has the wanted key; `blank_key`: a blank line has it.
    pub(in crate::pages) fn go_to_key(
        &mut self,
        rereads: bool,
        keyed: bool,
        blank_key: bool,
        has_key: impl Fn(&R) -> bool,
    ) -> Moved {
        let typed = self.row().is_some();
        let mut known = keyed || self.reached == Reached::Read;
        let mut stood_on = Some(self.at);
        let mut runs = 0;
        if self.at != 0 {
            // Typed lines gone at the top; the line the test stood on moves up, or is one of them.
            let gone = if rereads {
                self.lines.iter().take_while(|line| line.is_typed()).count()
            } else {
                0
            };
            stood_on = self.at.checked_sub(gone);
            runs = self.read(0, rereads);
        }
        loop {
            known |= stood_on == Some(self.at);
            match self.row() {
                None if blank_key => return Moved::new(true, runs),
                None => break,
                Some(row) if !rereads && has_key(row) => return Moved::new(true, runs),
                Some(_) => runs += self.next(rereads),
            }
        }
        let Some(back) = stood_on.filter(|&at| at != self.at && (known || !typed)) else {
            return Moved::new(false, runs);
        };
        runs += self.read(back, rereads);
        if typed && rereads && back == 0 {
            self.reached = Reached::Replaces;
        }
        Moved::new(false, runs)
    }

    /// The client reads line `at` and stands on it, or on the one it finds instead; how many lines it reads.
    fn read(&mut self, mut at: usize, rereads: bool) -> usize {
        let mut runs = 0;
        while rereads && self.lines.get(at).is_some_and(Line::is_typed) {
            self.lines.remove(at);
            at = at.saturating_sub(1);
            runs += 1;
        }
        if self.lines.is_empty() {
            self.lines.push(Line::Blank);
        }
        let typed = self.lines[at].is_typed();
        self.land(
            at,
            if at == 0 || typed {
                Reached::Read
            } else {
                Reached::Below
            },
        );
        runs + usize::from(!typed)
    }

    /// The line below, or a new one at the end; how many lines the client reads.
    fn next(&mut self, rereads: bool) -> usize {
        if self.at + 1 == self.lines.len() {
            self.lines.push(Line::Blank);
        }
        self.read(self.at + 1, rereads)
    }

    fn land(&mut self, at: usize, reached: Reached) {
        self.at = at;
        self.reached = reached;
    }
}

#[cfg(test)]
#[path = "held_lines_tests.rs"]
mod tests;
