//! The stored form of a key a record op looks up: its primary key, a scan position and a secondary-key `Find('=')` as the SQL columns hold
//! them (the Time and DateTime rounding of `sqltime`, the 20 decimals of `decimal_column`). A temporary table keeps its values. Entry: `Session::stored_key`.

use super::*;

impl Session {
    /// `pk`, a primary key looked up in the record's store, as the SQL columns hold it (see [`Session::sql_key`]); a temporary table keeps it.
    pub(crate) fn stored_key(&self, rec: &Rec, t: &TableDef, pk: Vec<Value>) -> Vec<Value> {
        if rec.borrow().temporary {
            return pk;
        }
        let pk = crate::sqltime::rounded_key(&pk);
        match self.engine.program.objects[t.object as usize].table.as_ref() {
            Some(schema) => crate::decimal_column::stored_key(t, schema, pk),
            None => pk,
        }
    }

    /// The scan position `pos` of key `key` of the record's table as the SQL columns compare it (`decimal_column::stored_position`); a temporary table keeps it.
    pub(crate) fn stored_position(&self, rec: &Rec, t: &TableDef, key: usize, pos: Vec<Value>) -> Vec<Value> {
        match self.engine.program.objects[t.object as usize].table.as_ref() {
            Some(schema) if !rec.borrow().temporary => crate::decimal_column::stored_position(t, schema, key, pos),
            _ => pos,
        }
    }

    /// Whether `Find('=')` of `rec`, whose current key is a secondary key, finds no row because of a Decimal key value of more than 20 decimals
    /// (`decimal_column::unique_lookup_misses`): `row` is the row the primary key reached.
    pub(crate) fn unique_lookup_misses(&self, rec: &Rec, t: &TableDef, row: &[Value]) -> bool {
        let r = rec.borrow();
        r.key != 0
            && self.engine.program.objects[t.object as usize]
                .table
                .as_ref()
                .is_some_and(|schema| crate::decimal_column::unique_lookup_misses(t, schema, r.key, &r.fields, row))
    }
}
