//! Finding a row in the rows a list has read (`PageState::window_at`). A GoToKey walks the view from its first row, so the
//! row it asks for is the one after the row found last: that place is looked at first. Searching all the rows for each
//! row passed made one GoToKey over the 38,000 rows of the Field table take over a minute.

use super::{PageState, same_key};
use al_builtins::value::Value;

impl PageState {
    /// Where the row `key` names stands in the rows read ([`PageState::window`]), if it was read.
    pub fn window_at(&self, key: &[Value]) -> Option<usize> {
        let last = self.window_found.get();
        let is = |i: usize| self.window.get(i).is_some_and(|w| same_key(&w.key, key));
        let at = [last + 1, last]
            .into_iter()
            .find(|&i| is(i))
            .or_else(|| self.window.iter().position(|w| same_key(&w.key, key)));
        if let Some(at) = at {
            self.window_found.set(at);
        }
        at
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::pages::WindowRow;

    fn read(keys: &[i32]) -> PageState {
        let row = |&k: &i32| WindowRow {
            key: vec![Value::Integer(k)],
            stored: Vec::new(),
            shown: Vec::new(),
        };
        PageState {
            window: keys.iter().map(row).collect(),
            ..PageState::default()
        }
    }

    #[test]
    fn a_row_is_found_wherever_the_last_one_was() {
        let mut st = read(&[10, 20, 30, 40]);
        for k in [10, 20, 40, 10, 30, 30, 99, 40, 20] {
            let want = st.window.iter().position(|w| same_key(&w.key, &[Value::Integer(k)]));
            assert_eq!(st.window_at(&[Value::Integer(k)]), want, "{k}");
        }
        // The rows changed: the place remembered is past the end, or holds another row.
        st.window.truncate(1);
        assert_eq!(st.window_at(&[Value::Integer(20)]), None);
        assert_eq!(st.window_at(&[Value::Integer(10)]), Some(0));
    }
}
