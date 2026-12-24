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
    /// (`written`), into a field of another type (`typed_boolean_into_field`, which names the pins): a Normal field outside the
    /// primary key, of a non-temporary record of the session's company, in an en-US session, as in every cell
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
        let f = &t.fields[pos];
        let record = {
            let r = rec.borrow();
            !r.temporary && r.company.is_none()
        };
        let measured =
            record && f.stored && f.id < 2_000_000_000 && !t.keys[0].contains(&pos) && self.global_language() == 1033;
        let converted = measured.then(|| self.typed_boolean_cell(v, t, pos))??;
        self.assume_typed_boolean(rec, t, pos, converted.is_err());
        Some(converted)
    }

    /// What the Boolean `v`, written as such, gives in the field at `pos` of `t`; `None` for another value or field type, and for
    /// an Option field with captions, or whose member of the ordinal of `v` is missing or blank.
    pub(crate) fn typed_boolean_cell(&self, v: &Value, t: &TableDef, pos: usize) -> Option<Result<Value, Signal>> {
        let Value::Boolean(b) = v else { return None };
        let ty = &t.fields[pos].ty;
        if let RtType::Option(members) = ty {
            let named = members.get(usize::from(*b)).is_some_and(|m| !m.trim().is_empty());
            if !named || !self.option_without_captions(t, pos) {
                return None;
            }
        }
        let from28 = self.has(al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28);
        typed_boolean_into_field(*b, ty, from28)
    }

    /// Marks the assumption for a served call that differs from the pinned cells (corpus:"LT FRC Probe"/CellBool) in a fact:
    /// - the field is in a key;
    /// - an Option field has other than three members, or a blank one (the cells have A,B,C);
    /// - the call raises (`raises`) outside the body of a TryFunction whose result is used, or while the field holds an earlier
    ///   filter or value, which a later statement can read.
    pub(crate) fn assume_typed_boolean(&self, rec: &crate::records::Rec, t: &TableDef, pos: usize, raises: bool) {
        let option = match &t.fields[pos].ty {
            RtType::Option(members) => members.len() != 3 || members.iter().any(|m| m.trim().is_empty()),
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
        if option || t.keys.iter().any(|k| k.contains(&pos)) || (raises && (!self.own_used_try_alone() || earlier())) {
            assume(Assumption::FieldRefTypedBooleanShapes);
        }
    }
}
