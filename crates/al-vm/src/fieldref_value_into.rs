//! A value given to a field through a FieldRef or in a Variant (`FieldRef.Value`, `Validate`, `SetRange`, `SetFilter`, the Record
//! calls that take a Variant): [`Session::other_type_value`] asks the one table (al-builtins `fieldref_convert`) and holds the
//! scope a cell runs in; [`Session::fieldref_value_into`] is the value `FieldRef.Value := V` stores.

use crate::Session;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::fieldref_convert;
use al_builtins::native::Signal;
use al_builtins::ops;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

/// The first number of the system fields (SystemId, SystemCreatedAt, ...): no cell has one.
const FIRST_SYSTEM_FIELD: u32 = 2_000_000_000;

impl Session {
    /// What the value `v` gives in the field at `pos` of `t`: BC's conversion or its error. A cell or call without
    /// a pin (`fieldref_convert::pinned`) runs through the assumption `fieldref-other-type-value`, in the scope its probe measures:
    /// GlobalLanguage 1033 and a field that is no system field. The record's state (temporary, filter group, key field,
    /// FlowField, FlowFilter, field of a table extension, stored row) changes no cell (the probe's `State_*` tests).
    /// `variant`: whether the value is written as a Variant, `None` when the caller cannot tell; only a Guid field reads it.
    /// `pinned_call`: the call is one the pins run on every value (a write, or the filter call of `Session::other_type_filter`).
    /// `None`: a cell nobody measured, and the caller goes on as before.
    pub(crate) fn other_type_value(
        &self,
        t: &TableDef,
        pos: usize,
        v: &Value,
        variant: Option<bool>,
        pinned_call: bool,
    ) -> Option<Result<Value, Signal>> {
        let f = t.fields.get(pos)?;
        let en_us = self.global_language() == 1033;
        let from28 = self.has(al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28);
        let read = f.ty == RtType::Guid && (matches!(v, Value::Text(_) | Value::Code(_)) || !from28);
        let variant = match variant {
            None if read => return None,
            known => known.unwrap_or(true),
        };
        let converted = fieldref_convert::into_field(v, &f.ty, variant, from28, self)?;
        // The errors follow the language. The pins of a number from 0 to 31 in a Date field and of a text read as a Guid hold for
        // 1033 only.
        let en_us_pin = match f.ty {
            RtType::Date => matches!(v, Value::Integer(0..=31) | Value::BigInteger(0..=31)),
            RtType::Guid => !variant && matches!(v, Value::Text(_) | Value::Code(_)),
            _ => false,
        };
        if !(pinned_call && fieldref_convert::pinned(v, &f.ty) && (en_us || !en_us_pin)) {
            if !en_us || f.id >= FIRST_SYSTEM_FIELD {
                return None;
            }
            assume(Assumption::FieldRefOtherTypeValue);
        }
        Some(converted)
    }

    /// The value `v` for the field at `pos` of type `ty`: a value of another type converts or raises as
    /// `variant_into_field_cells` says; anything else converts as an assignment does.
    pub(crate) fn fieldref_value_into(
        &self,
        rec: &crate::records::Rec,
        t: &TableDef,
        pos: usize,
        fty: &RtType,
        v: &Value,
        written: Option<al_builtins::fieldref_variant_cells::WrittenArg>,
    ) -> Result<Value, Signal> {
        if let Some(r) = self.typed_boolean_write(rec, t, pos, v, written) {
            return r;
        }
        match self.variant_into_field_cells(t, pos, v, false, written)? {
            Some(r) => r,
            None => ops::convert(v.clone(), fty),
        }
    }
}
