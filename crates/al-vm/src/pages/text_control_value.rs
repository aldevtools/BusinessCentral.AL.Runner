//! `TestField.SetValue` of a value that is not a Text, on a control bound to a Text or Code field or variable (moved out of controls.rs).
//! Pinned by corpus:"LT Y80 ST Tests" (needs corpus bump).
//!
//! What a Text or Code control makes of a SetValue of a value that is not a Text. Entry points:
//! `text_control_value`.

use super::*;

/// What a Text or Code control makes of a value that is not a Text.
pub(super) enum TextConv {
    /// The text the control takes.
    Text(String),
    /// Not handled here: the generic conversion follows.
    Other,
}

/// The length a Text or Code control's field allows.
fn bounded_text_len(ty: &RtType) -> Option<usize> {
    match ty {
        RtType::Text(Some(n)) => Some(*n as usize),
        RtType::Code(Some(n)) => Some(*n as usize),
        _ => None,
    }
}

impl Session {
    /// The text a Text or Code control takes from `arg`:
    /// - a Decimal is its Format text (1.11, `1,234`, `100,000`; corpus:"LT Y14 SM Tests"/TestPage_SetValue_DecimalOnTextControl; Y80_ST_Card_TxtCtl_Decimals and
    ///   _CdCtl_Decimals);
    /// - an Integer or BigInteger is its digits, with no thousands separator (Y80_ST_Card_TxtCtl_Integers `int 1234567`,
    ///   _BigIntegers `big 5000000000`; the same on a List and on a Code control). On a control bound to a variable it is unprobed
    ///   (assumption setvalue-whole-number-into-text-control; WhseItemTrackingPageHandler of SCM RTAM Item Tracking-II sets a Decimal);
    /// - a Boolean (`Yes`, `YES` on a Code control), a Duration, an Option and an Enum value are their Format text:
    ///   `1 minute 30 seconds`, `B`, the caption `First Kind` (Y80_ST_Card_TxtCtl_Others, _TxtCtl_Enums, and the _CdCtl_ twins);
    /// - any value whose text is longer than the field is not refused at the SetValue: the control shows it and the save at Close
    ///   raises the error with the code TestWrapped (Y80_ST_*_ShortCtl_*, and a Guid on a Text[30] control in Y80_ST_*_TxtCtl_Others).
    pub(super) fn text_control_value(
        &mut self,
        st: &St,
        idx: usize,
        ty: &RtType,
        arg: &Value,
        rec_bound: bool,
    ) -> Result<TextConv, Signal> {
        if !matches!(ty, RtType::Text(_) | RtType::Code(_)) || matches!(arg, Value::Text(_) | Value::Code(_)) {
            return Ok(TextConv::Other);
        }
        // Pinned on a control bound to a variable, Text and Code: an Integer (14, 1234, -3) and the Decimal 14.0 enter their digits
        // (corpus:"LT AO TestPage Probes"/NumberIntoTextVariable, corpus:"LT AO TestPage Probes"/NumberIntoCodeVariable NumberIntoTextVariable, NumberIntoCodeVariable). A BigInteger and any other
        // Decimal (a fraction, a thousand or more: Format puts a separator in) are not.
        let pinned_number = match arg {
            Value::Integer(_) => true,
            Value::Decimal(d) => d.fract().is_zero() && d.abs() < rust_decimal::Decimal::from(1000),
            _ => false,
        };
        if matches!(arg, Value::Decimal(_) | Value::BigInteger(_)) && !rec_bound && !pinned_number {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::SetValueWholeNumberIntoTextControl);
        }
        let text = match arg {
            Value::Integer(i) => i.to_string(),
            Value::BigInteger(i) => i.to_string(),
            Value::Decimal(_) | Value::Duration(_) | Value::Option(..) | Value::Enum(..) | Value::Boolean(_) => {
                match al_builtins::format::format_value(arg, 0, 0, &*self) {
                    Ok(t) => t,
                    Err(_) => return unsupported("SetValue on a text control whose Format fails"),
                }
            }
            other => match ops::convert(other.clone(), &RtType::Text(None)) {
                Ok(Value::Text(full)) => {
                    // Dates, times, GUIDs and the like convert the generic way unless they are longer than the field.
                    return Ok(match bounded_text_len(ty) {
                        Some(max) if rec_bound && Value::text_len(&full) > max => TextConv::Text(full.to_string()),
                        _ => TextConv::Other,
                    });
                }
                _ => return Ok(TextConv::Other),
            },
        };
        // Longer than the field: the entry is held for the page's save (`overlong_entry.rs`).
        if rec_bound && bounded_text_len(ty).is_some_and(|max| Value::text_len(&text) > max) {
            return Ok(TextConv::Text(text));
        }
        // The Format text goes through the control's own conversion (upper case on a Code control, the length of a variable).
        let converted = ops::convert(Value::Text(text.into()), ty)?;
        Ok(TextConv::Text(self.control_text(st, idx, &converted)?.to_string()))
    }

    /// The text a control shows after a SetValue whose text is longer than the field (`PageState::held_entries`).
    pub(super) fn deferred_value_read(st: &St, idx: usize) -> Option<Value> {
        st.borrow().held_entries.text(idx).map(|t| Value::Text(t.into()))
    }
}
