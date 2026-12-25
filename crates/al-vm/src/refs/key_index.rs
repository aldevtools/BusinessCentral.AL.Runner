//! `RecordRef.KeyIndex(i)`: the KeyRef of a key, or the error of an index outside the keys.

use super::{Rec, handle, index_out_of_bounds, int_arg, key_fields};
use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::native::Signal;
use al_builtins::value::{LibraryValue, Value};
use al_data::TableDef;

impl Session {
    pub(super) fn recordref_key_index(&mut self, rec: Rec, t: &TableDef, args: &[Value]) -> Result<Value, Signal> {
        let i = int_arg(args, 0)?;
        self.mark_key_order(t.object, true);
        let bt = self.base_table(t);
        if i64::from(i) > bt.keys.len() as i64 {
            self.answer_without_system_key(&bt);
        }
        match usize::try_from(i - 1).ok().filter(|k| *k < self.key_count(&bt)) {
            Some(k) => Ok(handle("KeyRef", LibraryValue::KeyRef(rec, k))),
            // Any index outside the keys: corpus PR 2462, LTExRaiseSitesExcludeFlag.al `keyindex_99`, through
            // assumption `last-error-flag-runtime-errors`. A table with a `Removed` key (its own or an
            // extension's, which are not in `keys`) raises the array error instead.
            None => {
                assume(Assumption::LastErrorFlagRuntimeErrors);
                let removed = self.engine.program.objects[t.object as usize]
                    .table
                    .as_ref()
                    .is_some_and(|d| !d.removed_key_declared_in.is_empty());
                let e = if removed {
                    let (message, code) = al_ir::INDEX_OUTSIDE_ARRAY;
                    crate::transactions::al_error_code(message, code)
                } else {
                    index_out_of_bounds()
                };
                Err(al_builtins::native::flag_same_text(e))
            }
        }
    }

    /// `RecordRef.CurrentKeyIndex([i])`: select key `i`, or read the current key's number.
    pub(super) fn recordref_current_key_index(
        &mut self,
        rec: Rec,
        t: &al_data::TableDef,
        args: &mut [Value],
    ) -> Result<Value, Signal> {
        let bt = self.base_table(&t);
        let base = bt.keys.len();
        if let Some(v) = args.first() {
            let i = int_arg(std::slice::from_ref(v), 0)?;
            let count = self.key_count(&bt) as i64;
            if i > base as i64 {
                self.answer_without_system_key(&bt);
            }
            if i < 1 || i > count || self.current_key_disabled(&bt, &rec, (i - 1) as usize) {
                return Err(self.current_key_index_error(&bt, &t.name, i, count));
            }
            let mut r = rec.borrow_mut();
            if (i as usize) <= base {
                r.key = i as usize - 1;
                r.adhoc = None;
            } else {
                let fields = key_fields(&bt, base).expect("a counted key");
                r.key = base;
                r.adhoc = Some((base, fields));
            }
            return Ok(Value::Integer(i as i32));
        }
        let r = rec.borrow();
        Ok(Value::Integer(match &r.adhoc {
            _ if r.key < base => self.current_key_number(&bt, &rec, r.key),
            Some((_, f)) if r.key == base && key_fields(&bt, base).as_ref() == Some(f) => {
                match self.has_system_id_key(&bt) {
                    true => self.current_system_key_number(&bt),
                    // The sorting on the SystemId of a table without that key is no key of it.
                    false => {
                        self.answer_without_system_key(&bt);
                        -1
                    }
                }
            }
            _ => -1,
        }))
    }
}
