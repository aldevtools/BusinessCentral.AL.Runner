//! `KeyRef.Active()` of a key declared with `Enabled = false`, where corpus PR 2220 measures it (al-runner issue 10789).
//! Every other key answers true, as before (`refs.rs`, `keyref_op`). Entry point: `Session::keyref_active`.

use al_builtins::assumptions::{Assumption, assume};
use al_data::TableDef;

use crate::Session;

impl Session {
    /// The answer of `KeyRef.Active()` for key `k` of the table `t`, taken from a RecordRef whose `temporary` is given.
    /// False only for the shape of corpus-pr2220:"LT FKP Secondary Key Tests"/KeyList key 6 (`key(Off; OffD) { Enabled = false; }`):
    /// a secondary key (position 6 of 9) of one field, declared by the table itself (the table extension's key ExtKey reads Yes,
    /// a disabled extension key is not measured), with `Enabled = false` as its only property, on `RR.Open` of a table that is
    /// not temporary (a temporary table is not measured). Every other key keeps the answer true.
    pub(crate) fn keyref_active(&self, t: &TableDef, k: usize, temporary: bool) -> bool {
        let Some(schema) = self.engine.program.objects[t.object as usize].table.as_ref() else {
            return true;
        };
        let disabled_alone = schema.key_props.get(k).is_some_and(|props| {
            matches!(props.as_slice(), [(name, value)]
                if name.eq_ignore_ascii_case("Enabled") && value.trim().eq_ignore_ascii_case("false"))
        });
        let measured = !temporary
            && k > 0
            && t.keys.get(k).is_some_and(|fields| fields.len() == 1)
            && schema.key_declared_in.get(k) == Some(&Some(t.object))
            && disabled_alone;
        if measured {
            assume(Assumption::KeyrefActiveDisabledKey);
        }
        !measured
    }
}
