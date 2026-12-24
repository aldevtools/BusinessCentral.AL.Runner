//! `held_lines_cells.txt`: one cell a line, `PAGE_STEPS | step=answer key/qty runs | ... | table rows`. The page kinds: KL (all
//! three triggers), V6 (OnNewRecord), V0 (none, its runs are not visible: `-`), EMP, EXT and SUB (OnAfterGetCurrRecord with an
//! empty body, of a page extension, of a subscriber). Steps: Ky and Kz type the key K1 and K2, Set types Qty 5, KeyM1, KeyOwn
//! and KeyBlank go to the key M1 of the table, to K1 and to the blank key, Upd is CurrPage.Update, Close closes the page.

use super::{HeldLines, Step};
use std::collections::BTreeMap;

type Row = (String, i32);

/// The part of a page with the runner's side of a line: what is typed, saved and in the table.
struct Part {
    held: HeldLines<Row>,
    rereads: bool,
    row: Row,
    dirty: bool,
    stored: bool,
    /// Qty was typed after the key.
    keyed: bool,
    table: BTreeMap<String, i32>,
}

impl Part {
    /// False: the table has the key already.
    fn leave(&mut self) -> bool {
        if self.dirty {
            if !self.stored && self.table.contains_key(&self.row.0) {
                return false;
            }
            self.table.insert(self.row.0.clone(), self.row.1);
            self.held.saved(self.row.clone());
        }
        true
    }

    fn arrive(&mut self) {
        self.row = self.held.row().cloned().unwrap_or_default();
        self.stored = self.held.row().is_some();
        self.dirty = false;
        self.keyed = false;
    }

    fn step(&mut self, step: Step) -> (bool, usize) {
        if let Some(answer) = self.held.stays(step, self.dirty) {
            return (answer, 0);
        }
        if !self.leave() {
            return (false, 0);
        }
        let moved = self.held.step(step, self.rereads);
        self.arrive();
        (moved.answer, moved.runs)
    }

    fn go_to_key(&mut self, want: &str) -> (bool, usize) {
        let blank = want.is_empty();
        if let Some(answer) = self.held.go_to_key_stays(self.dirty, self.row.0 == want, blank) {
            return (answer, 0);
        }
        if !self.leave() {
            return (false, 0);
        }
        let moved = self
            .held
            .go_to_key(self.rereads, self.keyed, blank, |row| row.0 == want);
        self.arrive();
        (moved.answer, moved.runs)
    }

    fn types_qty(&mut self) {
        self.keyed = !self.row.0.is_empty();
        let at_once = if self.keyed {
            !self.held.waits_for_a_step()
        } else {
            self.held.stored_at_first_field()
        };
        if at_once && !self.stored {
            self.table.insert(self.row.0.clone(), 0);
            self.held.saved((self.row.0.clone(), 0));
            self.stored = true;
        }
        self.row.1 = 5;
        self.dirty = true;
    }

    fn types_key(&mut self, key: &str) {
        self.row.0 = key.to_string();
        self.dirty = true;
    }

    /// The answer, where the step has one, and the lines read.
    fn does(&mut self, step: &str) -> (Option<bool>, usize) {
        let (answer, runs) = match step {
            "First" => self.step(Step::First),
            "Prev" => self.step(Step::Previous),
            "Next" => self.step(Step::Next),
            "Last" => self.step(Step::Last),
            "KeyM1" => self.go_to_key("M1"),
            "KeyL1" => self.go_to_key("L1"),
            "KeyOwn" => self.go_to_key("K1"),
            "KeyBlank" => self.go_to_key(""),
            _ => return (None, self.changes(step)),
        };
        (Some(answer), runs)
    }

    fn changes(&mut self, step: &str) -> usize {
        match step {
            "Set" => self.types_qty(),
            "Ky" => self.types_key("K1"),
            "Kz" => self.types_key("K2"),
            "New" | "Upd" | "Close" if !self.leave() => {}
            "New" => {
                self.held.start_line();
                self.arrive();
                return 1;
            }
            "Upd" => {
                self.held = HeldLines::open(true);
                self.arrive();
                return 3;
            }
            "Close" => {}
            _ => panic!("no step {step}"),
        }
        0
    }
}

fn runs_of(cell: &str) -> String {
    let (name, steps) = cell.split_once(" | ").expect("a cell has steps");
    let page = name.split('_').next().expect("a cell names its page");
    let mut part = Part {
        held: HeldLines::open(false),
        rereads: !matches!(page, "V0" | "V6"),
        row: Row::default(),
        dirty: false,
        stored: false,
        keyed: false,
        table: BTreeMap::new(),
    };
    let mut out = vec![name.to_string()];
    for step in steps.split(" | ").take_while(|step| !step.starts_with("table")) {
        let step = step.split([' ', '=']).next().expect("a step has a name");
        let (answer, runs) = part.does(step);
        let answer = answer.map_or("", |yes| if yes { "=Yes" } else { "=No" });
        let runs = if page == "V0" {
            "-".to_string()
        } else {
            runs.to_string()
        };
        out.push(match step {
            "Close" => format!("Close {runs}"),
            _ => format!("{step}{answer} /{}/{} {runs}", part.row.0, part.row.1),
        });
    }
    let rows: String = part.table.iter().map(|(key, qty)| format!(" /{key}/{qty}/")).collect();
    out.push(format!("table{rows}"));
    out.join(" | ")
}

#[test]
fn every_cell_reads_as_on_bc() {
    let wrong: Vec<String> = include_str!("held_lines_cells.txt")
        .lines()
        .filter(|cell| runs_of(cell) != **cell)
        .map(|cell| format!("BC     {cell}\nrunner {}", runs_of(cell)))
        .collect();
    assert!(wrong.is_empty(), "{} cells\n{}", wrong.len(), wrong.join("\n"));
}

/// The error a test ends with is the one of a line typed below a typed line only (`T_KL_NewSetNextSet`).
#[test]
fn a_line_is_below_a_typed_one_after_next_only() {
    let mut held: HeldLines<i32> = HeldLines::open(false);
    held.saved(1);
    held.start_line();
    assert!(!held.below_typed_line());
    let mut held: HeldLines<i32> = HeldLines::open(false);
    held.saved(1);
    held.step(Step::Next, true);
    assert!(held.below_typed_line());
}
