//! The rows of a linked table element's record as a reader gets them, against the rows it would get without the view and the
//! link an XmlPort export gives the element (`al_builtins::xport_view`): only a reader that gets others counts as assumed
//! (`xmlport-linked-pass-view`). Readers: the export's own passes, and a record method of AL code on the record or a copy of it.

use super::*;
use al_builtins::assumptions::{Assumption, add_hit_bits, assume, take_hit_bits};
use al_data::TableDef;

/// More rows than this are not compared: the Integer table holds two billion. Such a read counts as assumed.
const COMPARED: usize = 100_000;

/// What a reader takes of the rows of a view.
#[derive(Clone)]
pub(crate) enum Taken {
    /// Their number, counted up to a limit.
    Number(usize),
    /// At most `upto` of them in the order of the view (`forward`) or against it, from position `after` on.
    Rows {
        after: Option<Vec<Value>>,
        forward: bool,
        upto: usize,
    },
}

impl Taken {
    /// All rows in the order of the view.
    pub(crate) const ALL: Taken = Taken::first(usize::MAX);

    /// The first `upto` rows in the order of the view.
    pub(crate) const fn first(upto: usize) -> Taken {
        Taken::Rows {
            after: None,
            forward: true,
            upto,
        }
    }
}

impl Session {
    /// Before `method` reads `rec`: a view an export noted counts as assumed where the answer is another one without it. Of a
    /// method that reads rows the rows decide, and the note is taken off `rec` until [`Session::xp_noted_read_end`].
    pub(crate) fn xp_noted_read(&mut self, method: RecordOp, rec: &Rec, args: &[Value]) -> Option<XportNote> {
        if !al_builtins::xport_view::is_noted(&rec.borrow()) {
            return None;
        }
        let taken = match (method, args) {
            (RecordOp::Count, _) => Taken::Number(usize::MAX),
            (RecordOp::IsEmpty, _) => Taken::Number(1),
            (RecordOp::Next, []) => self.xp_next_rows(rec, 1),
            (RecordOp::Next, [Value::Integer(steps)]) => self.xp_next_rows(rec, *steps),
            // One row; a Next() after it is a read of its own.
            (RecordOp::FindFirst | RecordOp::FindSet, _) => Taken::first(1),
            (RecordOp::FindLast, _) => Taken::Rows {
                after: None,
                forward: false,
                upto: 1,
            },
            (RecordOp::Find, _) => Taken::ALL,
            (RecordOp::CalcSums, _) => {
                self.xp_read_both(rec, |me, now, other| {
                    let fields = crate::partial::positions(args)?;
                    me.calc_sums(now, &fields)?;
                    me.calc_sums(other, &fields)?;
                    let (now, other) = (now.borrow(), other.borrow());
                    Ok(now.fields.iter().zip(&other.fields).all(|(a, b)| a.identical(b)))
                });
                return Some(std::mem::take(&mut rec.borrow_mut().filters.xport));
            }
            _ => {
                Self::note_view_read(method, rec, args);
                return None;
            }
        };
        self.xp_rows_read(rec, taken);
        Some(std::mem::take(&mut rec.borrow_mut().filters.xport))
    }

    /// After the read of [`Session::xp_noted_read`].
    pub(crate) fn xp_noted_read_end(rec: &Rec, note: Option<XportNote>) {
        if let Some(note) = note {
            rec.borrow_mut().filters.xport = note;
        }
    }

    /// The rows `Next(steps)` passes over.
    pub(super) fn xp_next_rows(&mut self, rec: &Rec, steps: i32) -> Taken {
        let after = self.table(rec).ok().map(|t| {
            let r = rec.borrow();
            position(&t, r.key, &r.fields)
        });
        Taken::Rows {
            after,
            forward: steps > 0,
            upto: steps.unsigned_abs() as usize,
        }
    }

    /// [`Session::row_passes`] for a row `rec` loads: the filters can differ and let it through all the same.
    pub(crate) fn xp_row_passes(&mut self, rec: &Rec, t: &TableDef, row: &[Value]) -> Result<bool, Signal> {
        if !al_builtins::xport_view::is_noted(&rec.borrow()) {
            return self.row_passes(rec, t, row);
        }
        self.xp_read_both(rec, |me, now, other| {
            Ok(me.row_passes(now, t, row)? == me.row_passes(other, t, row)?)
        });
        let note = std::mem::take(&mut rec.borrow_mut().filters.xport);
        let passes = self.row_passes(rec, t, row);
        Self::xp_noted_read_end(rec, Some(note));
        passes
    }

    /// `rec` is read as `taken`: assumed when the view without the two rules gives something else.
    pub(super) fn xp_rows_read(&mut self, rec: &Rec, taken: Taken) {
        self.xp_read_both(rec, |me, now, other| me.xp_same_rows(now, other, taken));
    }

    /// `same` reads `rec` as it is and as it would be without the two rules, both without a note: assumed when they do not give the same.
    fn xp_read_both(&mut self, rec: &Rec, same: impl FnOnce(&mut Session, &Rec, &Rec) -> Result<bool, Signal>) {
        if !xport_view::view_differs(&rec.borrow()) {
            return;
        }
        let other = xport_view::without_rules(&rec.borrow());
        let mut now = rec.borrow().clone();
        now.filters.xport = XportNote::default();
        // Only the two answers count here, not the paths they take.
        let hits = take_hit_bits();
        let same = other.is_some_and(|other| {
            let [now, other] = [now, other].map(|r| Rc::new(RefCell::new(r)));
            same(self, &now, &other).unwrap_or(false)
        });
        take_hit_bits();
        add_hit_bits(hits);
        if !same {
            assume(Assumption::XmlportLinkedPassView);
        }
    }

    fn xp_same_rows(&mut self, a: &Rec, b: &Rec, taken: Taken) -> Result<bool, Signal> {
        let t = self.table(a)?;
        let (after, forward, upto, number) = match taken {
            Taken::Number(upto) => (None, true, upto, true),
            Taken::Rows { after, forward, upto } => (after, forward, upto, false),
        };
        let mut next = |of: &Rec, after: &mut Option<Vec<Value>>| -> Result<Option<Vec<Value>>, Signal> {
            let (key, ascending) = (of.borrow().key, of.borrow().ascending);
            let row = self.scan(of, &t, ascending == forward, after.take())?;
            *after = row.as_ref().map(|row| position(&t, key, row));
            Ok(row.map(|row| t.primary_key(&row)))
        };
        let (mut after_a, mut after_b) = (after.clone(), after);
        for _ in 0..upto.min(COMPARED) {
            match (next(a, &mut after_a)?, next(b, &mut after_b)?) {
                (None, None) => return Ok(true),
                (Some(x), Some(y)) if number || ops::compare_keys(&x, &y)? => {}
                _ => return Ok(false),
            }
        }
        Ok(upto <= COMPARED)
    }
}
