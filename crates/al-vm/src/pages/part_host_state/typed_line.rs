//! The line typed on a part whose link is not applied (`no_row.rs`) and not saved yet: what each step, `Close()` and the end of
//! the test do with it. One table for both part kinds (assumption const-part-shows-no-row, cells R6 of corpus PR 2615):
//!
//! | line | step | answer | save |
//! |---|---|---|---|
//! | typed | First() and Previous() on a ListPart's first line, Last() on a CardPart | `answer_on_line` | not tried |
//! | typed | any other step, New(), CurrPage.Update, a host action | `answer_on_line` when it fails, no error | once |
//! | refused (a save failed before) | the same, also after more values were typed | `answer_on_line` | not again |
//! | typed | `Close()` | raises the error of the save | once |
//! | typed | the last variable goes away, or a test without an error ends | the value is lost without an error | once |
//! | typed | the test ends with an error | the error of the save takes its place | once |
//! | refused | `Close()` | no error, and no close trigger runs on the part or its host | not again |
//! | refused | both ends | nothing | not again |
//!
//! A key typed over the one of a stored line is never saved. Where the part shows the whole key the line shows it until the
//! next step reads the stored row again, and every other value typed on it is lost with it (`ML_QK_*`, `EL_QnK_*`). Where the
//! part does not show the whole key only the key goes, and at once (`XL_QK_O`, `XL_Ql2_O`).

use super::*;
use al_builtins::page_op::PageMethod;

impl Session {
    /// Saves the line of part `st`, whose link is not applied, before a step. `Left::Stay` when it cannot be saved, now or
    /// before: the part stays on it and nothing is raised (`ML_Q_N`, `MC_0Q_P`, `ML_Qn_*`). A key typed on a stored line goes first
    /// (`ML_QK_W`, `ML_QnK_W`).
    pub(in crate::pages) fn leave_line_without_link(&mut self, st: &St) -> Result<Left, Signal> {
        self.drop_key_typed_on_stored_line(st)?;
        if st.borrow().refused {
            return Ok(Left::Stay);
        }
        match self.save_row(st) {
            Err(Signal::Error(e)) => {
                al_builtins::native::refuse_unpinned_text(&e, "The error list of a page row")?;
                let key_ctl = self.key_control(st);
                let mut s = st.borrow_mut();
                s.errors.push((key_ctl, e.message));
                s.refused = true;
                Ok(Left::Stay)
            }
            saved => saved.map(|()| Left::Go),
        }
    }

    /// The answer of First, Next, Previous or Last on the line of part `st` that stays where it is: on a stored one First() says
    /// Yes, on a ListPart only from its first line (`RL_2Q6_F`, `RL_2Qn3Q6_F`), and so does Last() on a ListPart.
    pub(super) fn answer_on_line(&self, st: &St, how: PageMethod, list_part: bool) -> bool {
        if st.borrow().draft {
            return false;
        }
        match how {
            PageMethod::First => !list_part || Self::held_lines(st, |held| held.on_first_line()),
            PageMethod::Last => list_part,
            _ => false,
        }
    }

    /// Whether the line of part `st` was typed and no save of it was tried. A key typed over a stored one is never saved.
    fn unsaved_line_without_link(&mut self, st: &St) -> Result<bool, Signal> {
        let typed = {
            let s = st.borrow();
            s.open && s.dirty && !s.refused
        };
        Ok(typed && self.link_not_applied(st) && self.stored_line_with_typed_key(st)?.is_none())
    }

    /// Whether the open page `host` has a part whose link is not applied, on a typed line that is not saved: when the test ends
    /// with an error, the page closes and the error of a save that fails takes the place of the test's (`ML_Q_O`, `MC_0K_L`,
    /// `S_KL_E_SetNextSet`).
    pub(in crate::pages) fn holds_unsaved_line_without_link(&mut self, host: &St) -> Result<bool, Signal> {
        if !host.borrow().open {
            return Ok(false);
        }
        for (_, child) in Self::open_parts_with_hidden(host) {
            if self.unsaved_line_without_link(&child)? {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// Whether the open page `host` has a part whose link is not applied, on a line a step could not save: `Close()` then runs no
    /// OnQueryClosePage and no OnClosePage, neither on the part nor on the host (`EL_Q_NX`, `EC_0Qp_X`, `EL_SetNextSet_X`). With a
    /// key typed over the one of the stored line the refusal is forgotten and they run (`EL_QnK_X`).
    pub(in crate::pages) fn holds_refused_line_without_link(&mut self, host: &St) -> Result<bool, Signal> {
        for (_, child) in Self::open_parts_with_hidden(host) {
            let refused = child.borrow().refused;
            if refused && self.link_not_applied(&child) && self.stored_line_with_typed_key(&child)?.is_none() {
                return Ok(true);
            }
        }
        Ok(false)
    }

    /// Before an action of its host or its own, the typed line of part `st` is saved; whether it stays unsaved, without an error
    /// (`T_KL_SetNextSetUpd`, `V6_SetNextSetUpd`).
    pub(in crate::pages) fn line_stays_before_action(&mut self, st: &St) -> Result<bool, Signal> {
        Ok(self.link_not_applied(st) && matches!(self.leave_line_without_link(st)?, Left::Stay))
    }

    /// The host of part `st` closes: a line a step could not save and a key typed on a stored line are gone, and `Close()` ends
    /// without an error (`ML_Q_NX`, `V*_QK_X`).
    pub(in crate::pages) fn drop_refused_line_without_link(&mut self, st: &St) -> Result<(), Signal> {
        if self.link_not_applied(st) {
            self.drop_key_typed_on_stored_line(st)?;
            st.borrow_mut().drop_refused_line();
        }
        Ok(())
    }

    /// The last variable of `host` goes away: what was typed on its parts whose link is not applied is saved, and lost without an
    /// error when it cannot be (`ML_Q_E`, `ML_Q_T0`, `Read_KL_SetNextSet`).
    pub(in crate::pages) fn save_lines_without_link(&mut self, host: &St) -> Result<(), Signal> {
        for (_, child) in Self::open_parts_with_hidden(host) {
            if self.link_not_applied(&child) {
                self.leave_line_without_link(&child)?;
            }
        }
        Ok(())
    }

    /// After control `idx` of part `st` was typed on. A key typed on a stored line is gone at once where the part does not show
    /// the whole key (`XC_0QK_O`, `XL_Ql2_O`). A key typed on a new line whose insert failed makes it a line no save was tried of,
    /// and takes the error off the list (`RL_0Kn2_V`, `EL_0Kn2_X`); another value does not (`EL_0KnQ_X`).
    pub(in crate::pages) fn typed_on_line_without_link(&mut self, st: &St, idx: usize) -> Result<(), Signal> {
        if !self.link_not_applied(st) {
            return Ok(());
        }
        if self.stored_line_with_typed_key(st)?.is_some() {
            if !self.shows_whole_key(st)? {
                self.drop_key_typed_on_stored_line(st)?;
            }
            return Ok(());
        }
        let new_line_refused = {
            let s = st.borrow();
            s.draft && s.refused
        };
        if new_line_refused && self.binds_key_field(st, idx)? {
            let key_ctl = self.key_control(st);
            let mut s = st.borrow_mut();
            s.refused = false;
            s.errors.retain(|(at, _)| *at != key_ctl);
        }
        Ok(())
    }

    /// Whether control `idx` of part `st` is bound to a field of the key.
    fn binds_key_field(&self, st: &St, idx: usize) -> Result<bool, Signal> {
        let ir::Binding::Field(pos) = page_of(&self.engine(), st).controls[idx].binding else {
            return Ok(false);
        };
        Ok(self.table(&self.page_rec(st))?.keys[0].contains(&pos))
    }

    /// Runs action `idx` of page `st`, a host or a part of its own. On a part whose link is not applied the line typed is saved
    /// before it (`save_before_action`). One that cannot be saved stays as it was typed, without an error (`RL_2Q6_A`, `RL_2Q6_H`);
    /// else the part opens again on its blank line, also after an empty OnAction (`GL_Ql2_A`, `XC_0Qn2_H`). A line that was not
    /// typed on since a step reached it is not measured: it stays.
    pub(in crate::pages) fn action_with_lines_without_link(&mut self, st: &St, idx: usize) -> Result<Value, Signal> {
        let own = self.link_not_applied(st);
        let fields = own.then(|| self.page_rec(st).borrow().fields.clone());
        let host = if own {
            st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade())
        } else {
            Some(st.clone())
        };
        // The parts typed on, before the action saves their lines.
        let typed: Vec<(usize, St)> = host
            .iter()
            .flat_map(Self::open_parts_with_hidden)
            .filter(|(_, child)| child.borrow().dirty && (!own || Rc::ptr_eq(child, st)))
            .collect();
        let result = self.action_invoke_body(st, idx);
        if let Some(fields) = fields {
            let refused = st.borrow().refused;
            if refused {
                self.page_rec(st).borrow_mut().fields = fields;
                st.borrow_mut().dirty = true;
            }
        }
        let result = result?;
        let Some(host) = host.filter(|h| h.borrow().open) else {
            return Ok(result);
        };
        for (i, child) in typed {
            let stored = {
                let c = child.borrow();
                c.open && c.cursor == Cursor::Row && !c.draft && !c.refused
            };
            if stored && self.link_not_applied(&child) {
                self.open_part_without_link_again(&host, i, &child)?;
            }
        }
        Ok(result)
    }

    /// The row part `st` stands on, stored, whose key the test typed over: the row as it was read. `None` for any other line.
    pub(super) fn stored_line_with_typed_key(&mut self, st: &St) -> Result<Option<Vec<Value>>, Signal> {
        let stored = {
            let s = st.borrow();
            s.cursor == Cursor::Row && !s.draft && s.dirty
        };
        if !stored {
            return Ok(None);
        }
        let read = self.page_xrec_fields(st);
        let rec = self.page_rec(st);
        let key = self.table(&rec)?.primary_key(&read);
        if Self::same_key(&key, &self.row_key(&rec)?) {
            return Ok(None);
        }
        Ok(Some(read))
    }

    /// A step takes a key typed on a stored line back: the row keeps its key, and what else was typed stays (`L_O_QK_*`,
    /// `C_N_QK_*`, `V6_SetKeyM1KyNext`).
    pub(super) fn drop_key_typed_on_stored_line(&mut self, st: &St) -> Result<(), Signal> {
        let Some(read) = self.stored_line_with_typed_key(st)? else {
            return Ok(());
        };
        let rec = self.page_rec(st);
        if self.shows_whole_key(st)? {
            // The row stays as it is stored, without the other values typed on it.
            rec.borrow_mut().fields = read.into();
            let mut s = st.borrow_mut();
            s.dirty = false;
            s.refused = false;
            return Ok(());
        }
        let key_fields = self.table(&rec)?.keys[0].clone();
        let mut fields = rec.borrow().fields.to_vec();
        for at in key_fields {
            fields[at] = read[at].clone();
        }
        rec.borrow_mut().fields = fields.into();
        Ok(())
    }

    /// Whether part `st` shows every field of the key (`Va`, `Vc`, `KL_QK`); false when one (`V0`, `Vb`, `Vd`) or more are not
    /// shown (`TL_QK`, `TC_0QK`).
    pub(super) fn shows_whole_key(&self, st: &St) -> Result<bool, Signal> {
        let rec = self.page_rec(st);
        let engine = self.engine();
        let controls = &page_of(&engine, st).controls;
        Ok(self.table(&rec)?.keys[0].iter().all(|at| {
            controls
                .iter()
                .any(|c| matches!(c.binding, ir::Binding::Field(p) if p == *at))
        }))
    }

    /// Whether part `st` goes on showing a key typed on the stored line until the next step reads the row: where it shows the
    /// whole key (`Va_L_O_QK_F`, `V6_SetLastKyFirst`).
    pub(super) fn shows_typed_key(&mut self, st: &St) -> Result<bool, Signal> {
        Ok(self.stored_line_with_typed_key(st)?.is_some() && self.shows_whole_key(st)?)
    }
}
