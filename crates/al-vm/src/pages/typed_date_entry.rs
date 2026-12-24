//! Which entries of a TestPage SetValue on a Date or DateTime control are refused before the text is read: a text in a Variant.
//!
//! Entry point: `Session::typed_date_entry`.

use super::*;

impl Session {
    /// A Variant that holds a Text or a Code is no typed text: BC refuses every one tried (`Evaluate:Conversion`, on BC 27
    /// `Conversion`), also one it reads when it is typed (corpus-pr2681:"TP DateTime Text More Tests"/DateTimeControl_SetValueOfVariantHoldingText_Refused and
    /// corpus-pr2681:"TP DateTime Text More Tests"/DateControl_SetValueOfVariantHoldingText_Refused).
    pub(super) fn typed_date_entry(&self, ty: &RtType, arg: &Value, from_variant: bool) -> Result<(), Signal> {
        if from_variant
            && matches!(ty, RtType::Date | RtType::DateTime)
            && matches!(arg, Value::Text(_) | Value::Code(_))
        {
            return unsupported(format!(
                "SetValue of a Text in a Variant on a {} control (Business Central raises a conversion error)",
                ty.describe()
            ));
        }
        Ok(())
    }
}
