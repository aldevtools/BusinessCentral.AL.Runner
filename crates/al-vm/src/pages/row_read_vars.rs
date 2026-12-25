//! The page variables as the read of each row left them, on a page with a start row (`PageState::start_row`).
//!
//! BC's client keeps for each row what the page's controls showed when it read the row, also for a control outside the
//! repeater. The open of a Card or ListPlus on its start row reads the other rows of the view after it, so the variables then
//! hold the values of another row than the one the page stands on: handed B3 of B1..B3 the page reads `B3 B2 B1`, its header
//! control over a variable that OnAfterGetRecord sets shows `HB3`, and `HB2` after Previous (al-runner issue 6924; corpus pull
//! request 2703, "LT WR3 S CardRep Tests"/Hand_B3_stay_prev).
//! AL code of the page sees the variables as they are: only the test's read of a control sees the row's values.
//! Entry points: `note_row_read_vars` (after OnAfterGetRecord), `with_row_read_vars` (around a control read).

use super::*;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::page_op::PageMethod;
use al_builtins::value::Instance;

/// What the variables of the page's instance, then of each extension's instance, held after a row's OnAfterGetRecord.
pub type RowReadVars = Vec<Vec<Value>>;

impl Session {
    /// The instances whose variables the controls of `st` show: the page's own and its extensions'.
    fn control_instances(st: &St) -> Vec<Rc<RefCell<Instance>>> {
        let s = st.borrow();
        let own = s.instance.iter().cloned();
        own.chain(s.ext_instances.iter().map(|(_, i)| i.clone())).collect()
    }

    /// Notes the page variables after the OnAfterGetRecord of the row with `key`, on a page with a start row.
    pub(super) fn note_row_read_vars(&mut self, st: &St, key: Vec<Value>) {
        if st.borrow().start_row.is_none() {
            return;
        }
        let vars = Self::control_instances(st)
            .iter()
            .map(|i| i.borrow().globals.iter().map(held).collect())
            .collect();
        st.borrow_mut().row_read_vars.insert(key, vars);
    }

    /// Runs `read`, a read of a control by the test, with the page variables as the read of the row the page stands on left
    /// them. A variable that changed since the last OnAfterGetRecord keeps its value, and so does every variable where no
    /// OnAfterGetRecord ran for the row or the last one did.
    pub(super) fn with_row_read_vars<T>(
        &mut self,
        st: &St,
        read: impl FnOnce(&mut Self) -> Result<T, Signal>,
    ) -> Result<T, Signal> {
        if st.borrow().start_row.is_none() || st.borrow().cursor != Cursor::Row || st.borrow().draft {
            return read(self);
        }
        let key = self.row_key(&self.page_rec(st))?;
        let (row, last) = {
            let s = st.borrow();
            let last = s.agr_row.as_ref().filter(|k| !Self::same_key(k, &key));
            (
                s.row_read_vars.get(&key).cloned(),
                last.and_then(|k| s.row_read_vars.get(k).cloned()),
            )
        };
        let (Some(row), Some(last)) = (row, last) else {
            return read(self);
        };
        let mut swapped = Vec::new();
        for ((instance, row), last) in Self::control_instances(st).into_iter().zip(row).zip(last) {
            for (slot, (of_row, of_last)) in row.into_iter().zip(last).enumerate() {
                let now = instance.borrow().globals[slot].clone();
                if same(&now, &of_last) {
                    instance.borrow_mut().globals[slot] = of_row;
                    swapped.push((instance.clone(), slot, now));
                }
            }
        }
        let result = read(self);
        for (instance, slot, now) in swapped {
            instance.borrow_mut().globals[slot] = now;
        }
        result
    }

    /// Whether kept control `idx` of `st`, an expression over page variables only, shows the value those variables give now
    /// (`with_row_read_vars`): on the row of a page with a start row BC shows it with the value of the control over the
    /// variable itself, after every step the cells hold (corpus pull request 2703, "LT WR3 S CardRep Tests"/Hand_B3_stay_prev_expression
    /// `prev=B2/eB2`). An expression that calls a codeunit procedure is in no cell.
    pub(super) fn shown_follows_variables(&mut self, st: &St, idx: usize) -> Result<bool, Signal> {
        let engine = self.engine();
        let page = page_of(&engine, st);
        let ir::Binding::Expr(r) = page.controls[idx].binding else {
            return Ok(false);
        };
        let object = st.borrow().object as usize;
        let variables_only = shown::pure_routine(&engine.program, object, r, shown::PURE_CALLS);
        let on_row = st.borrow().cursor == Cursor::Row && !st.borrow().draft;
        if !variables_only || !on_row || st.borrow().start_row.is_none() || !self.get_record_only_cell(st)? {
            return Ok(false);
        }
        let key = self.row_key(&self.page_rec(st))?;
        if st.borrow().row_read_vars.get(&key).is_none() {
            return Ok(false);
        }
        assume(Assumption::ListValidateFilterGetRecordOnly);
        Ok(true)
    }

    /// The calls that read what a control shows for the row (`with_row_read_vars`). Not Caption: a CaptionClass over a page
    /// variable shows the variable as it is (handed B3 after `B3 B2 B1`: value `B3`, caption `B1`).
    pub(super) fn reads_control(method: PageMethod) -> bool {
        Self::field_read(method)
            || matches!(
                method,
                PageMethod::Editable
                    | PageMethod::Enabled
                    | PageMethod::HideValue
                    | PageMethod::ShowMandatory
                    | PageMethod::Visible
            )
    }
}

/// The value a variable holds now: a record variable and an array share their content, so they are copied.
fn held(v: &Value) -> Value {
    match v {
        Value::Array(a) => Value::Array(Rc::new(RefCell::new(a.borrow().clone()))),
        Value::Record(r) => Value::Record(Rc::new(RefCell::new(r.borrow().clone()))),
        v => v.clone(),
    }
}

/// Whether a variable holds the value noted; `false` for a kind that does not compare (a codeunit, a list).
fn same(now: &Value, noted: &Value) -> bool {
    match (now, noted) {
        (Value::Array(a), Value::Array(b)) => Session::same_values(&a.borrow(), &b.borrow()),
        (Value::Record(a), Value::Record(b)) => Session::same_values(&a.borrow().fields, &b.borrow().fields),
        (a, b) => Session::same_values(std::slice::from_ref(a), std::slice::from_ref(b)),
    }
}
