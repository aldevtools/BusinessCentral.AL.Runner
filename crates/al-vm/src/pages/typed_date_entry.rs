//! Which entries of a TestPage SetValue on a Date or DateTime control are refused before the text is read: a text in a Variant, and
//! under another language the texts whose reading is only assumed (assumption `testpage-typed-date-text`).
//!
//! Entry point: `Session::typed_date_entry`.

use super::*;
use al_builtins::pagefmt::{AssumedDateText, ControlFormat, assumed_date_text};

const MEASURED_LANGUAGES: [i32; 2] = [1033, 1031];

impl Session {
    /// A Variant that holds a Text or a Code is no typed text: BC refuses every one tried (`Evaluate:Conversion`, on BC 27
    /// `Conversion`), also one it reads when it is typed (corpus-pr2681:"TP DateTime Text More Tests"/DateTimeControl_SetValueOfVariantHoldingText_Refused and
    /// corpus-pr2681:"TP DateTime Text More Tests"/DateControl_SetValueOfVariantHoldingText_Refused).
    /// GlobalLanguage 1031 reads the assumed texts as 1033 does, except the date words, and words the refusal in German
    /// (corpus-pr2681:"TP DateTime Text More Tests"/DateTimeControl_SetValueUnderGlobalLanguage1031_MonthFirst,
    /// corpus-pr2681:"TP DateTime Text Tests"/DateTimeControl_SetValueUnderGlobalLanguage1031_DateForms_AsUnder1033 and
    /// corpus-pr2681:"TP DateTime Text More Tests"/DateTimeControl_SetValueUnderGlobalLanguage1031_DateWords_Refused); no other language is
    /// measured.
    pub(super) fn typed_date_entry(
        &self,
        ty: &RtType,
        arg: &Value,
        from_variant: bool,
        fmt: &ControlFormat,
    ) -> Result<(), Signal> {
        let (RtType::Date | RtType::DateTime, Value::Text(text) | Value::Code(text)) = (ty, arg) else {
            return Ok(());
        };
        if from_variant {
            return unsupported(format!(
                "SetValue of a Text in a Variant on a {} control (Business Central raises a conversion error)",
                ty.describe()
            ));
        }
        let language = self.global_language();
        match assumed_date_text(text, ty, fmt) {
            Some(AssumedDateText::Refused | AssumedDateText::ReadWord) if language != 1033 => {
                unsupported("a refused text or a date word on a DateTime control under another language than 1033")
            }
            Some(AssumedDateText::Read) if !MEASURED_LANGUAGES.contains(&language) => unsupported(
                "SetValue of this date text on a Date or DateTime control under another language than 1033 and 1031 (not pinned)",
            ),
            _ => Ok(()),
        }
    }
}
