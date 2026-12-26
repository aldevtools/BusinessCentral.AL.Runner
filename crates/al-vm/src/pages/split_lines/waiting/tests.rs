//! `cells.txt`: every thirteenth of the cells BC 28.5 answered (corpus pull request 2824): name, page, `H2` when another
//! head has rows too, the steps of the test, BC's answer. `Client` is the page around the list: a store, a typed line and the
//! code that changes rows.

use super::*;
use std::collections::BTreeMap;

const NO_SPLIT: &str = "NOSPLIT";
/// The text of a number that is missing in the call that brought waiting changes. `asserterror` does not catch it.
const CLR: &str = "CLR";

#[derive(Clone, Copy, PartialEq)]
enum Dirty {
    No,
    New,
    Row,
}

struct Client {
    /// The page's field runs code.
    coded: bool,
    /// The page has OnAfterGetCurrRecord.
    reads_rows: bool,
    store: BTreeMap<i32, String>,
    other: BTreeMap<i32, String>,
    /// The values of listed rows that are not stored under their key any more.
    gone: BTreeMap<i32, String>,
    lines: SplitLines,
    dirty: Dirty,
    number: Option<i32>,
    typed_no: Option<i32>,
    typed: String,
    armed: Option<(String, i32, i32, bool)>,
    at: String,
}

fn key(number: i32) -> RowKey {
    vec![Value::Integer(number)]
}

fn number(key: &[Value]) -> i32 {
    match key {
        [Value::Integer(n)] => *n,
        other => panic!("not a key of these tests: {other:?}"),
    }
}

impl Client {
    fn new(page: &str, other: bool) -> Client {
        let rows = |all: &[(i32, &str)]| all.iter().map(|&(n, t)| (n, t.to_string())).collect::<BTreeMap<_, _>>();
        let store = rows(&[(10, "A"), (20, "B"), (40, "C"), (80, "D"), (160, "E")]);
        Client {
            coded: page.starts_with("HRC "),
            reads_rows: page.starts_with("HRG") || page.starts_with("HRAC"),
            lines: SplitLines {
                rows: store.keys().map(|&n| Some(key(n))).collect(),
                ..SplitLines::default()
            },
            store,
            other: if other {
                rows(&[(10, "A"), (20, "B")])
            } else {
                BTreeMap::new()
            },
            gone: BTreeMap::new(),
            dirty: Dirty::No,
            number: None,
            typed_no: None,
            typed: String::new(),
            armed: None,
            at: String::new(),
        }
    }

    fn stored(&self) -> Vec<RowKey> {
        self.store.keys().map(|&n| key(n)).collect()
    }

    /// A call of the list that may bring the waiting changes.
    fn call<T>(&mut self, f: impl FnOnce(&mut SplitLines, &[RowKey]) -> T) -> T {
        let stored = self.stored();
        let result = f(&mut self.lines, &stored);
        if self.lines.waiting.is_empty() {
            self.gone.clear();
        }
        result
    }

    fn fire(&mut self) {
        let Some((kind, no, to, own)) = self.armed.take() else {
            return;
        };
        let store = if own { &mut self.store } else { &mut self.other };
        let before = store.get(&no).cloned();
        match kind.as_str() {
            "Del" | "RDel" | "All" => drop(store.remove(&no)),
            "Ins" => drop(store.insert(no, "I".to_string())),
            "Ren" => {
                let row = store.remove(&no).expect("the row to rename");
                store.insert(to, row);
            }
            "Mod" => drop(store.insert(no, "M".to_string())),
            _ => panic!("change {kind}"),
        }
        let change = match kind.as_str() {
            "All" => RowChange::Many,
            _ if !own || kind == "Mod" => return,
            "Ins" => RowChange::Inserted(key(no)),
            "Ren" => RowChange::Renamed(key(no), key(to)),
            _ => RowChange::Removed(key(no)),
        };
        self.lines.waiting.push(change);
        if let Some(before) = before.filter(|_| own && kind != "Ins") {
            self.gone.entry(no).or_insert(before);
        }
    }

    fn free_number(&self) -> Result<i32, &'static str> {
        let Ok(formula) = self.lines.formula(&RtType::Integer) else {
            return Err(NO_SPLIT);
        };
        let n = formula.to_i32().expect("an Integer");
        Ok(match self.store.contains_key(&n) {
            false => n,
            true => match self.store.range(n + 1..).next() {
                Some((next, _)) => n + (next - n) / 2,
                None => n + 10000,
            },
        })
    }

    fn current(&self) -> Option<i32> {
        self.lines.rows[self.lines.cur].as_deref().map(number)
    }

    fn shown(&self, row: &Option<RowKey>) -> (i32, String) {
        let Some(n) = row.as_deref().map(number) else {
            return (0, String::new());
        };
        (
            n,
            self.gone
                .get(&n)
                .or_else(|| self.store.get(&n))
                .cloned()
                .unwrap_or_default(),
        )
    }

    fn save(&mut self) -> Result<bool, &'static str> {
        let n = match std::mem::replace(&mut self.dirty, Dirty::No) {
            Dirty::No => return Ok(false),
            Dirty::Row => self.current().expect("a stored row"),
            Dirty::New => match self.typed_no.or(self.number) {
                Some(n) => n,
                None => self.free_number()?,
            },
        };
        self.store.insert(n, std::mem::take(&mut self.typed));
        let cur = self.lines.cur;
        self.lines.rows[cur] = Some(key(n));
        (self.typed_no, self.number) = (None, None);
        Ok(true)
    }

    fn save_and_arrive(&mut self) -> Result<(), &'static str> {
        if self.save()? {
            self.call(|lines, stored| lines.arrive(Call::Page, stored));
        }
        Ok(())
    }

    fn set(&mut self, field: &str, value: &str) -> Result<(), &'static str> {
        let runs_code = self.coded || field != "Tag";
        let first = self.dirty == Dirty::No;
        let new = self.current().is_none() || self.dirty == Dirty::New;
        self.dirty = if new { Dirty::New } else { Dirty::Row };
        match new {
            true => self.typed += value,
            false => self.typed = value.to_string(),
        }
        if self.coded {
            self.fire();
        }
        if !new && runs_code {
            self.call(|lines, stored| lines.arrive(Call::RowValue, stored));
        }
        if new && first && self.typed_no.is_none() {
            if runs_code {
                self.call(|lines, stored| lines.arrive(Call::FirstValue, stored));
            }
            match self.free_number() {
                Ok(n) => self.number = Some(n),
                Err(_) if runs_code => return Err(CLR),
                Err(_) => {}
            }
        }
        Ok(())
    }

    fn new_line(&mut self) -> Result<(), &'static str> {
        let saved = self.save()?;
        if self.reads_rows {
            if saved {
                self.call(|lines, stored| lines.arrive(Call::Page, stored));
            }
            self.lines.start_line(false);
            return self.free_number().map(drop);
        }
        let waited = !self.lines.waiting.is_empty();
        match self.call(SplitLines::new_line) {
            NewLine::Between => match self.free_number() {
                Err(_) if waited => Err(CLR),
                number => number.map(drop),
            },
            NewLine::Last | NewLine::Inserted => Ok(()),
        }
    }

    fn walk(&mut self, how: PageMethod) -> Result<bool, &'static str> {
        let saved = self.save()?;
        if !self.reads_rows {
            return Ok(self.call(|lines, stored| lines.walk(how, saved, stored)));
        }
        if saved {
            self.call(|lines, stored| lines.arrive(Call::Page, stored));
        }
        let store = &self.store;
        Ok(self.lines.walk_reading_rows(how, |k| store.contains_key(&number(k))))
    }

    fn find(&mut self, how: &str, tag: &str) {
        let cur = self.lines.cur;
        let mut lines: Vec<usize> = (0..self.lines.rows.len()).collect();
        match how {
            "FindNextField" => lines.retain(|&i| i > cur),
            "FindPreviousField" => {
                lines.retain(|&i| i < cur);
                lines.reverse();
            }
            _ => {}
        }
        let shows = |&i: &usize| self.lines.rows[i].is_some() && self.shown(&self.lines.rows[i]).1 == tag;
        match lines.into_iter().find(shows) {
            Some(i) => self.lines.cur = i,
            None => self.at += "miss ",
        }
    }

    /// The rows from `First()` on.
    fn inventory(&mut self) -> Result<(), &'static str> {
        self.at += " list";
        self.walk(PageMethod::First)?;
        for _ in 0..12 {
            let (n, text) = self.shown(&self.lines.rows[self.lines.cur]);
            self.at += &format!(" {n}{text}");
            if !self.walk(PageMethod::Next)? {
                break;
            }
        }
        Ok(())
    }

    fn step(&mut self, step: &str) -> Result<(), &'static str> {
        let words: Vec<&str> = step.split(' ').collect();
        let number = |s: &str| s.parse::<i32>().expect("a number");
        match words[..] {
            ["arm", kind, no, to] => self.armed = Some((kind.to_string(), number(no), number(to), true)),
            ["armo", kind, no, to] => self.armed = Some((kind.to_string(), number(no), number(to), false)),
            ["fire"] => self.fire(),
            ["act"] | ["filter"] => {
                self.save_and_arrive()?;
                self.fire();
                if words[0] == "filter" {
                    self.lines.cur = 0;
                }
                // What `SplitLines::rows_read_again` stands for in this list.
                self.lines.waiting.push(RowChange::Many);
                self.call(|lines, stored| lines.arrive(Call::Page, stored));
            }
            ["hostfield"] => {
                self.save_and_arrive()?;
                self.fire();
                self.call(|lines, stored| lines.arrive(Call::Page, stored));
            }
            ["no", n] => {
                self.dirty = Dirty::New;
                self.typed_no = Some(number(n));
            }
            ["set", field, value] => self.set(field, value)?,
            ["move", "New"] => self.new_line()?,
            ["move", how] => drop(self.walk(method(how))?),
            ["walk"] => {
                for _ in 0..9 {
                    self.walk(PageMethod::Next)?;
                }
            }
            ["key", n] => {
                self.save_and_arrive()?;
                self.lines.cur = self.lines.position(&key(number(n))).expect("a listed row");
            }
            ["find", how, tag] => {
                self.save_and_arrive()?;
                self.find(how, tag);
            }
            ["at"] => {
                let (n, text) = match self.dirty {
                    Dirty::New => (self.typed_no.unwrap_or(0), self.typed.clone()),
                    Dirty::Row => (self.current().unwrap_or(0), self.typed.clone()),
                    Dirty::No => self.shown(&self.lines.rows[self.lines.cur]),
                };
                self.at += &format!("{n}/{text}");
            }
            ["inv"] => self.inventory()?,
            ["close"] => drop(self.save()?),
            _ => panic!("step {step}"),
        }
        Ok(())
    }
}

fn method(how: &str) -> PageMethod {
    match how {
        "First" => PageMethod::First,
        "Last" => PageMethod::Last,
        "Previous" => PageMethod::Previous,
        "Next" => PageMethod::Next,
        _ => panic!("move {how}"),
    }
}

fn answer(page: &str, other: bool, steps: &str) -> String {
    let mut client = Client::new(page, other);
    let end = match steps.split(';').try_for_each(|s| client.step(s)) {
        Err(CLR) => return CLR.to_string(),
        Err(text) => text.to_string(),
        Ok(()) => {
            let rows = client.store.iter().chain(&client.other);
            rows.map(|(n, text)| format!("{n}{text}")).collect::<Vec<_>>().join(" ")
        }
    };
    format!("at={} -> {end}", client.at)
}

#[test]
fn the_list_answers_as_business_central() {
    let mut wrong = Vec::new();
    let cells = include_str!("cells.txt")
        .lines()
        .map(|l| l.split('|').collect::<Vec<_>>());
    for cell in cells {
        let [name, page, other, steps, bc] = cell[..] else {
            panic!("cell {cell:?}");
        };
        let ours = answer(page, !other.is_empty(), steps);
        if ours != bc {
            wrong.push(format!("{name}: BC {bc}, the list {ours}"));
        }
    }
    assert!(wrong.is_empty(), "{} cells differ:\n{}", wrong.len(), wrong.join("\n"));
}
