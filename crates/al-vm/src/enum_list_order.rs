//! The order in which AL sees the values of an enum that several enum extensions extend (al-runner issue 10897): the one place that puts a
//! list of values in BC's order. `Object::enum_values` keeps the order of the program; a reader that looks a value up by its ordinal, name
//! or caption reads it there, and a reader that shows the list, or counts in it, comes here.
//!
//! The rule and its cells: al-sema `lower/ext_order.rs`, `enum_value_order`. Assumption `enum-extension-value-order`.

use super::*;

impl Session {
    /// Puts `values`, the values of enum `id` in the order of the program, in BC's order. `ordinal` gives the ordinal of one, and `read` the
    /// place the caller reads, `None` for the whole list. Marked where the order changes what is read.
    pub(crate) fn enum_list_order<T>(
        &self,
        id: u32,
        values: &mut [T],
        ordinal: impl Fn(&T) -> i32,
        read: Option<usize>,
    ) {
        let orders = &self.engine.program.enum_value_order;
        let Ok(at) = orders.binary_search_by_key(&id, |(e, _)| *e) else {
            return;
        };
        let order = &orders[at].1;
        let before = read.map(|i| values.get(i).map(&ordinal));
        values.sort_by_cached_key(|v| {
            let o = ordinal(v);
            order.iter().position(|&x| x == o).unwrap_or(usize::MAX)
        });
        if before.is_none() || before != read.map(|i| values.get(i).map(&ordinal)) {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::EnumExtensionValueOrder);
        }
    }

    /// The ordinals of enum `id` as the options of a page control, `index` the argument of `GetOption` (from 1); `OptionCount` has none and
    /// reads no order.
    pub(crate) fn enum_options(&self, id: u32, index: Option<&Value>) -> Vec<i32> {
        let values = &self.engine.program.objects[id as usize].enum_values;
        let mut options: Vec<i32> = values.iter().map(|(v, _)| *v).collect();
        if let Some(Value::Integer(i)) = index {
            let place = usize::try_from(i64::from(*i) - 1).unwrap_or(usize::MAX);
            self.enum_list_order(id, &mut options, |v| *v, Some(place));
        }
        options
    }
}
