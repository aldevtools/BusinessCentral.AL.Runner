//! `SetAscending` and `GetAscending`: the direction of one field of the current sorting, kept as a bit of
//! `RecordState::field_descending`. Entry points: `field_direction` (by `recmeta.rs`), `sorting_bits`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The bits of `RecordState::field_descending` that the fields of the sorting by `key` have: those of the key and the fields of the
/// primary key `primary` that follow it.
pub(crate) fn sorting_bits(key: &[usize], primary: &[usize]) -> u32 {
    let fields = key.len() + primary.iter().filter(|p| !key.contains(p)).count();
    if fields >= 32 { u32::MAX } else { (1u32 << fields) - 1 }
}

impl Session {
    /// `SetAscending(Field, Ascending)` and `GetAscending(Field)`. `SetAscending` on a data item that took a stored request page view
    /// rests on assumption `report-ext-save-values` where the stored sorting decides whether it is accepted (cells Proc_SP_V_P and
    /// Proc_SP_K_P of "RPT SVS Item Start Tests"); a read of the direction is marked as every read of that view is.
    pub(crate) fn field_direction(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        t: &TableDef,
        args: &[Value],
    ) -> Result<Value, Signal> {
        let without = (method == RecordOp::SetAscending)
            .then(|| self.without_stored_view(rec))
            .flatten();
        let done = self.direction_of(method, rec, t, args);
        if let Some(without) = without {
            let t = self.table(&without)?;
            if self.direction_of(method, &without, &t, args).is_ok() != done.is_ok() {
                assume(Assumption::ReportExtSaveValues);
            }
        }
        done
    }

    fn direction_of(&self, method: RecordOp, rec: &Rec, t: &TableDef, args: &[Value]) -> Result<Value, Signal> {
        let pos = arg_pos(args, 0)?;
        let key = rec.borrow().key;
        let Some(bit) = t.keys[key].iter().chain(&t.keys[0]).position(|&p| p == pos) else {
            let name = if method == RecordOp::GetAscending {
                "GetAscending"
            } else {
                "SetAscending"
            };
            // The field's name, not its caption (corpus:"LT SA Edges":
            // SetAscending_FieldOutsideTheKey_ErrorText, `Qty` for the field captioned 'LT Quantity').
            return Err(crate::transactions::al_error_code(
                &format!(
                    "Cannot call {name} on field {} because it is not part of the current sorting.",
                    t.fields[pos].name
                ),
                "DB:Ok",
            ));
        };
        // A primary key field that only follows the current key can be read but not set
        // (corpus:"LT SA Edges"/SetAscending_PrimaryKeyFieldFollowingTheKey; record/keys-sorting/
        // corpus:"LT AD SetAscending Ties"/Ties_AscendingFalseThenSetAscending, corpus:"LT AD SetAscending Ties"/Ties_ExplicitPrimaryKeyInKey). Asking it for the direction it already runs in after a per-field
        // SetAscending(KeyField, false) is accepted and changes nothing (corpus:"LT AD SetAscending Ties"/Ties_AscendingFalseThenSetAscending#'grp_desc_id_asc' `grp_desc_id_asc`).
        // The other requests for the direction it already has are not pinned.
        if method == RecordOp::SetAscending && bit >= t.keys[key].len() {
            let wanted = match args.get(1) {
                Some(v) => ops::truthy(v)?,
                None => return unsupported("SetAscending without a direction"),
            };
            let (ascending, descending) = {
                let r = rec.borrow();
                (r.ascending, r.field_descending)
            };
            if ascending && descending != 0 && wanted {
                return Ok(Value::Null);
            }
            if !ascending && !wanted && self.descends_as_stored(rec, t) {
                return Ok(Value::Null);
            }
            if !((ascending && descending == 0 && !wanted) || (!ascending && wanted)) {
                return unsupported(format!(
                    "SetAscending({}, {wanted}) on a primary key field that follows the key: the outcome is not pinned",
                    t.fields[pos].name
                ));
            }
            return Err(crate::transactions::al_error_code(
                &format!(
                    "The specified sorting could not be set on field '{}' with the key consisting of '{}'.",
                    t.fields[pos].name,
                    t.keys[key]
                        .iter()
                        .map(|&p| t.fields[p].name.as_str())
                        .collect::<Vec<_>>()
                        .join(",")
                ),
                "InvalidSortingFields",
            ));
        }
        if bit >= 32 {
            return unsupported(format!("{method} on the {bit}th field of a sorting"));
        }
        if method == RecordOp::GetAscending {
            let r = rec.borrow();
            return Ok(Value::Boolean(r.ascending && r.field_descending & (1 << bit) == 0));
        }
        let ascending = match args.get(1) {
            Some(v) => ops::truthy(v)?,
            None => return unsupported("SetAscending without a direction"),
        };
        // The direction holds for this record until a page hands its view back and forth
        // (corpus:"SPR Tests"/Action_SetAscending_ReadInTheSameTrigger_IsDescending
        // against ..._ReadByALaterAction); `Ascending` keeps its own, view-borne flag.
        let mut r = rec.borrow_mut();
        if !r.ascending {
            // After Ascending(false) every field of the key reads as descending, and the one field changes
            // (corpus:"LT SA Edges"/SetAscending_AfterAscendingFalse, `then_grp_true_view`). The primary key
            // fields that follow the key run descending too, so rows with equal key values stay in descending
            // order (corpus:"LT P161 Sort Views"/P161_SetAscending_Single_AscendingMethodAndTies
            // `back.walk`).
            r.ascending = true;
            r.field_descending = sorting_bits(&t.keys[key], &t.keys[0]);
        }
        if ascending {
            r.field_descending &= !(1 << bit);
        } else {
            r.field_descending |= 1 << bit;
        }
        Ok(Value::Null)
    }
}
