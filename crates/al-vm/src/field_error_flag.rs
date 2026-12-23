//! The text `GetLastErrorText(true)` answers for a `FieldError` (`Record` and `FieldRef`), by what the call was given (no
//! text, a text, or an ErrorInfo), and for the error a collecting scope raises for a collected one. `None` (or an unknown
//! origin): the corpus does not pin that shape, so the flag refuses.

use al_builtins::native::{ErrorOrigin, ErrorTextForm, NOT_CLASSIFIED, Signal, flag_measured, text_of};
use al_builtins::value::{ErrorInfoBuilt, Value};

/// The facts of a `FieldError` call that decide the flag's text.
pub(crate) struct Shape<'a> {
    pub value: &'a Value,
    pub filled: bool,
    /// The text, or the ErrorInfo's Message, is not empty.
    pub given_text: bool,
}

impl Shape<'_> {
    /// The value types and states corpus PR 2462 ran a `FieldError(Field, ErrorInfo)` with a Message on
    /// (LTExFieldErrorInfoExcludeFlag.al `FieldTypes`, `BlankRow`, `CaptionsAndKeys`).
    fn info_value_measured(&self) -> bool {
        match self.value {
            Value::Text(_)
            | Value::Code(_)
            | Value::Integer(_)
            | Value::Date(..)
            | Value::Option(..)
            | Value::Enum(..) => true,
            Value::Decimal(_) | Value::Boolean(_) => self.filled,
            _ => false,
        }
    }

    /// Whether the error a collecting scope raises for the collected copy is measured (`CollectScope`: a filled Text field
    /// and a Message).
    pub(crate) fn collected_measured(&self, built: Option<ErrorInfoBuilt>) -> bool {
        self.given_text
            && self.filled
            && matches!(self.value, Value::Text(_))
            && built == Some(ErrorInfoBuilt::CreateLiteral)
    }

    /// `FieldError(Field, ErrorInfo)`: the Message never shows. Pinned on a filled Text field with a literal Message and
    /// not collectible (corpus:"LT SN LET More Forms"/TryFieldErrorInfo) and with `ErrorInfo.Create()` raised outside a
    /// collecting scope (corpus:"LT SN LET More Forms"/FieldErrorInfoAndBlankDateTime_ExcludeFlag). Other measured shapes go
    /// through assumption `last-error-flag-runtime-errors`; an empty Message answers as no text at all, measured on Text,
    /// Option and Enum fields (`EmptyMessage`); a blank Option or Enum answers as a filled one. With the text goes whether a corpus test pins it.
    pub(crate) fn redacted_with_info(
        &self,
        field: &str,
        collectible: bool,
        built: Option<ErrorInfoBuilt>,
    ) -> Option<(String, bool)> {
        use ErrorInfoBuilt::{CreateLiteral, CreateNoMessage, Other};
        let built = built.filter(|b| *b != Other)?;
        let filled_text = self.filled && matches!(self.value, Value::Text(_));
        let (text, pinned) = if self.given_text && self.info_value_measured() {
            let pinned = filled_text && !collectible && built == CreateLiteral;
            (format!("FieldError on field {field}"), pinned)
        } else if !self.given_text && matches!(self.value, Value::Text(_) | Value::Option(..) | Value::Enum(..)) {
            let pinned = filled_text && collectible && built == CreateNoMessage;
            let blank = !self.filled && matches!(self.value, Value::Text(_));
            (no_text(field, blank), pinned)
        } else {
            return None;
        };
        Some((text, pinned))
    }

    /// `FieldError(Field)` and `FieldError(Field, Text)`. No text: corpus:"LT P86 Last Error"/FieldError_Exclude; "You must
    /// specify" of a blank Text, Code or Date field (corpus:"LT FET FieldError Text"/FieldErrorBlank_NoMessage_ExcludeFlag); a
    /// blank DateTime (corpus:"LT SN LET More Forms"/FieldErrorInfoAndBlankDateTime_ExcludeFlag). A text written as a literal,
    /// a local Text or Code variable or a concatenation (P86LastError.al:273, :279, FieldErrorTextVariable.al:65-82,
    /// corpus:"LT FET FieldError Text"/FieldErrorBlank_TextVariable_ExcludeFlag); a global Label or TextConst
    /// (corpus:"LT Err Text Exclude Label"/ExcludeFlag_FieldErrorWithLabelAndValue,
    /// corpus:"LT FETC FieldError Const"/FieldErrorTextConst_FilledAndBlank_ExcludeFlag). A text of another form is not pinned.
    pub(crate) fn redacted(
        &self,
        field: &str,
        blank_value: bool,
        form: ErrorTextForm,
        text: Option<&Value>,
    ) -> Option<String> {
        if !self.given_text {
            return Some(no_text(field, blank_value));
        }
        match (form, text.and_then(text_of)) {
            (ErrorTextForm::Literal | ErrorTextForm::Computed, _) => Some(format!(
                "FieldError on field {field}, message: Use FIELDERROR with a text constant to improve Telemetry details."
            )),
            (ErrorTextForm::Constant, Some(text)) if !text.contains("\r\n") => {
                Some(format!("FieldError on field {field}, message: {text}"))
            }
            _ => None,
        }
    }
}

/// `error`, the one a collecting scope raises for the errors `held` (not an Internal first one): after one measured
/// `FieldError` the flag answers the not-classified text (corpus PR 2462, LTExFieldErrorInfoExcludeFlag.al `CollectScope`);
/// after several, or any other error, the origin stays unknown.
pub(crate) fn scope_end_error(held: &[Value], error: Signal) -> Signal {
    match held {
        [one] if al_builtins::errorinfo::is_collected_field_error(one) => {
            flag_measured(error, ErrorOrigin::Redacted(NOT_CLASSIFIED.into()))
        }
        _ => error,
    }
}

/// `blank`: the call says "You must specify" (a blank Text, Code, Date or DateTime field).
fn no_text(field: &str, blank: bool) -> String {
    let what = if blank { "unspecified" } else { "incorrect" };
    format!("FieldError for {what} value of {field}")
}
