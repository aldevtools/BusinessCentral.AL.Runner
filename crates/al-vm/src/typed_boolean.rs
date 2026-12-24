//! A Boolean that lowering saw as a typed value, given to a FieldRef whose field has another type: which writes and filters are
//! served, and which of them run through the assumption `fieldref-typed-boolean-shapes`. The conversion itself is
//! `al_builtins::fieldref_variant_cells::typed_boolean_into_field`; the callers are `fieldref_value_into` (`Value`),
//! `fieldref_validate` (`Validate`) and `setrange_convert` (`SetRange`, `SetFilter`).

use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::fieldref_variant_cells::{WrittenArg, typed_boolean_into_field};
use al_builtins::native::Signal;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

impl Session {
    /// What `FieldRef.Value := X` and `FieldRef.Validate(X)` write for a Boolean `X` that lowering saw as a typed local
    /// (`written`), into a field of another type (`typed_boolean_into_field`, which names the pins): a field
    /// outside the primary key of a non-temporary record, in the scope of [`Self::typed_boolean_scope`], as in every cell
    /// (corpus:"LT FRC Probe"/CellBool). `FieldRef.Value(X)` is the same call as the assignment
    /// (corpus:"LT VRO Option Tests"/Write_RecordMember_TryFunction_Value), and so is `Validate := X`
    /// (corpus:"Probe Property Assign Forms"/Y36_RecordRef_Other_AssignForms). `None` for every other write: converted as
    /// before. A FieldRef of `KeyRef.FieldIndex` never comes here with `written` (`fieldref_op`).
    pub(crate) fn typed_boolean_write(
        &self,
        rec: &crate::records::Rec,
        t: &TableDef,
        pos: usize,
        v: &Value,
        written: Option<WrittenArg>,
    ) -> Option<Result<Value, Signal>> {
        if !matches!(written, Some(WrittenArg::FieldRefBoolean)) {
            return None;
        }
        let measured = !rec.borrow().temporary && !t.keys[0].contains(&pos) && self.typed_boolean_scope(rec, t, pos);
        let converted = measured.then(|| self.typed_boolean_cell(v, t, pos))??;
        self.assume_typed_boolean(rec, t, pos, converted.is_err(), true);
        Some(converted)
    }

    /// The field and session the cells have (corpus:"LT FRC Probe"/CellBool), for writes and filters alike: an en-US session, a
    /// record of the session's company, and a Normal field that an ordinary table declares itself. No cell measures a field of a
    /// table extension, a system field, a table of the platform, or a record opened for or changed to a named company.
    pub(crate) fn typed_boolean_scope(&self, rec: &crate::records::Rec, t: &TableDef, pos: usize) -> bool {
        let f = &t.fields[pos];
        let table = &self.engine.program.objects[t.object as usize];
        let own_field = || {
            let schema = table.table.as_ref();
            schema
                .and_then(|s| s.fields.get(pos))
                .is_some_and(|s| s.id == f.id && s.declared_in == Some(t.object))
        };
        self.global_language() == 1033
            && rec.borrow().company.is_none()
            && f.stored
            && f.id < 2_000_000_000
            && table.id.is_some_and(|id| id < 2_000_000_000)
            && own_field()
    }

    /// What the Boolean `v`, written as such, gives in the field at `pos` of `t`; `None` for another value or field type, and for
    /// an Option field with captions, whose member of the ordinal of `v` is missing or blank, or with a member that is a number
    /// (no cell has one).
    pub(crate) fn typed_boolean_cell(&self, v: &Value, t: &TableDef, pos: usize) -> Option<Result<Value, Signal>> {
        let Value::Boolean(b) = v else { return None };
        let ty = &t.fields[pos].ty;
        if let RtType::Option(members) = ty {
            let named = members.get(usize::from(*b)).is_some_and(|m| !m.trim().is_empty());
            let number = members.iter().any(|m| m.trim().parse::<i64>().is_ok());
            if !named || number || !self.option_without_captions(t, pos) {
                return None;
            }
        }
        let from28 = self.has(al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28);
        typed_boolean_into_field(*b, ty, from28)
    }

    /// Marks the assumption for a served call that differs from the pinned cells (corpus:"LT FRC Probe"/CellBool) in a fact:
    /// - the field is in a key;
    /// - an Option field has other members than A,B,C;
    /// - the value is not written as a local variable, a by-value parameter or a literal (`pinned_form` false; filters only);
    /// - the call raises (`raises`) outside the body of a TryFunction whose result is used, or while the field holds an earlier
    ///   filter or value, which a later statement can read.
    pub(crate) fn assume_typed_boolean(
        &self,
        rec: &crate::records::Rec,
        t: &TableDef,
        pos: usize,
        raises: bool,
        pinned_form: bool,
    ) {
        let option = match &t.fields[pos].ty {
            RtType::Option(members) => !members.iter().map(|m| m.as_str()).eq(["A", "B", "C"]),
            _ => false,
        };
        let earlier = || {
            let r = rec.borrow();
            let blank = match &r.fields[pos] {
                Value::Date(day, _) => *day == 0,
                Value::Guid(g) => *g == [0; 16],
                _ => false,
            };
            !blank || r.filters.iter().any(|f| f.field == pos)
        };
        let key = t.keys.iter().any(|k| k.contains(&pos));
        if option || !pinned_form || key || (raises && (!self.own_used_try_alone() || earlier())) {
            assume(Assumption::FieldRefTypedBooleanShapes);
        }
    }
}
