//! A value given to `RecordRef.Rename` for a primary key field, with what corpus PR 2462 measured where the conversion
//! fails (LTExRaiseSitesExcludeFlag.al `RecRefRename_too_long`, `RecRefRename_text_for_integer`).

use crate::Session;
use al_builtins::assumptions::{Assumption, assume, inherited_in};
use al_builtins::native::{AlError, ErrorOrigin, Signal, flag_measured, flag_same_text};
use al_builtins::ops;
use al_builtins::value::{RtType, Value};

impl Session {
    /// More values than the primary key has fields (corpus:"LT RfT Write"/Rename_Variants `rename_too_many`). Through a
    /// RecordRef the flag leaves the text (corpus PR 2462, LTExRaiseSitesExcludeFlag.al `RecRefRename_too_many` and its
    /// siblings).
    pub(crate) fn rename_argument_count_error(&self) -> Signal {
        let e = Signal::Error(Box::new(AlError {
            message: "The number of field arguments does not match the primary key size.".into(),
            code: "RenameArgument".into(),
            call_stack: String::new(),
            ..Default::default()
        }));
        if self.through_recordref { flag_same_text(e) } else { e }
    }

    /// A Rename argument converted to its key field's type.
    pub(crate) fn rename_argument(&self, v: &Value, ty: &RtType) -> Result<Value, Signal> {
        if self.through_recordref {
            self.recordref_rename_value(v, ty)
        } else {
            ops::convert(v.clone(), ty)
        }
    }

    /// [`ops::convert`] for a RecordRef.Rename argument. A Text too long for a Code key: the flag hides the value. A word
    /// into an Integer key raises the Evaluate error from 28 and `The type NavInteger is unknown.` on 27.
    fn recordref_rename_value(&self, v: &Value, ty: &RtType) -> Result<Value, Signal> {
        if let (Value::Text(s), RtType::Integer) = (v, ty)
            && !s.is_empty()
            && s.as_str().chars().all(|c| c.is_ascii_alphabetic())
        {
            let target = self.engine.target.as_ref();
            let from28 = inherited_in(target, al_version::recordref_rename_text_into_integer_evaluates(target));
            if let Some(e) = al_builtins::fieldref_variant_cells::text_evaluate_error(s.as_str(), ty, from28) {
                assume(Assumption::LastErrorFlagRuntimeErrors);
                let origin = if from28 {
                    ErrorOrigin::Redacted("The value \"<redacted>\" can't be evaluated into type Integer.".into())
                } else {
                    ErrorOrigin::SameText
                };
                return Err(flag_measured(e, origin));
            }
        }
        ops::convert(v.clone(), ty).map_err(|e| {
            let redacted = match &e {
                Signal::Error(x)
                    if x.code == "StringLengthExceeded" && matches!((v, ty), (Value::Text(_), RtType::Code(_))) =>
                {
                    ops::without_value(&x.message)
                }
                _ => None,
            };
            match redacted {
                Some(r) => flag_measured(e, ErrorOrigin::Redacted(r)),
                None => e,
            }
        })
    }
}
