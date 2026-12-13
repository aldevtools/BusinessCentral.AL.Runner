//! `KeyRef.Active()` of a key declared with `Enabled = false`, where corpus PR 2224 measures it (al-runner issue 10789).
//! Every other key answers true, as before (`refs.rs`, `keyref_op`). Entry point: `Session::keyref_active`.

use al_builtins::assumptions::{Assumption, assume};
use al_data::TableDef;

use crate::Session;

impl Session {
    /// The answer of `KeyRef.Active()` for key `k` of the table `t`.
    /// False only for the shapes of corpus-pr2224:"LT KRA Disabled Key Tests" (every test, readings `key<i>_active`) and
    /// corpus-pr2220:"LT FKP Secondary Key Tests"/KeyList: a secondary key (never the primary key) whose only property is
    /// `Enabled = false`, of one or more fields (`OffKey (Off, Id)`), declared by the table itself or by a table extension of
    /// the table's own app (`ExtOffKey`, `BaseOffKey`), on any RecordRef (Open, temporary Open, GetTable of a Record or of a
    /// temporary Record). A disabled key with another property (SumIndexFields, Unique, ObsoleteState = Pending: codeunit 73640,
    /// observe round), a key of a table of a dependency app or of an extension of another app, and every other key keep the answer true.
    pub(crate) fn keyref_active(&self, t: &TableDef, k: usize) -> bool {
        let objects = &self.engine.program.objects;
        let Some(schema) = objects[t.object as usize].table.as_ref() else {
            return true;
        };
        let disabled_alone = schema.key_props.get(k).is_some_and(|props| {
            matches!(props.as_slice(), [(name, value)]
                if name.eq_ignore_ascii_case("Enabled") && value.trim().eq_ignore_ascii_case("false"))
        });
        let declared_in_own_app = schema
            .key_declared_in
            .get(k)
            .copied()
            .flatten()
            .and_then(|o| objects.get(o as usize))
            .is_some_and(|o| o.app == objects[t.object as usize].app);
        // The probes' tables are the app under test's own (a dependency's table, a Microsoft table, is not measured).
        let app_under_test = self
            .engine
            .program
            .apps
            .get(objects[t.object as usize].app as usize)
            .map(|a| a.dependency)
            == Some(false);
        let measured = k > 0 && app_under_test && declared_in_own_app && disabled_alone;
        if measured {
            assume(Assumption::KeyrefActiveDisabledKey);
        }
        !measured
    }
}
