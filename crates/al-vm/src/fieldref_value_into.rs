//! `FieldRef.Value := V`: the value converted into the field's type, or the error BC raises (moved out of `refs.rs`).

use crate::Session;
use al_builtins::native::{Signal, unsupported};
use al_builtins::ops;
use al_builtins::value::{RtType, Value};
use al_data::TableDef;

impl Session {
    /// The value `v` for the field at `pos` of type `ty`: a Variant of a kind the field does not take converts or raises as
    /// `fieldref_variant_cells` says (`variant_into_field_cells`); a text that is no number raises its Evaluate error; a value into
    /// a Text or Code field is its Format text; anything else converts as an assignment does. An Integer into a Date field raises
    /// the date-format error where `fieldref_variant_cells::integer_into_date_field` answers for the facts of the write
    /// ([`Session::integer_into_date_write`], issue 9264).
    pub(crate) fn fieldref_value_into(
        &self,
        rec: &crate::records::Rec,
        t: &TableDef,
        pos: usize,
        fty: &RtType,
        v: &Value,
        written: Option<al_builtins::fieldref_variant_cells::WrittenArg>,
    ) -> Result<Value, Signal> {
        let from28 = self.has(al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28);
        // The facts are read only for the one pair `integer_into_date_field` answers.
        if let (Value::Integer(_), RtType::Date) = (v, fty) {
            let write = self.integer_into_date_write(rec, t, pos, written);
            let cell = al_builtins::fieldref_variant_cells::integer_into_date_field(
                v,
                fty,
                write,
                from28,
                self.supported_major(),
                self,
            );
            if let Some(e) = cell {
                return Err(e);
            }
        }
        if let Some(r) = self.variant_into_field_cells(t, pos, v, false, written)? {
            return r;
        }
        // A text that is no number into an Integer, BigInteger, Decimal or Boolean field raises the Evaluate error from BC 28 and
        // `The type Nav<Type> is unknown.` before; the field keeps its value (recordref-fieldref/fieldref/TestFieldRefValue.al:202
        // FieldRef_Value_TextIntoInteger_ErrorText, :229 FieldRef_Value_TextIntoNumberTypes): `abc` into each type, an
        // empty text into an Integer.
        if let Value::Text(s) | Value::Code(s) = v {
            let s = s.as_str();
            let letters = s.len() > 1 && s.bytes().all(|b| b.is_ascii_alphabetic());
            let (ty, nav, empty_pinned) = match fty {
                RtType::Integer => ("Integer", "NavInteger", true),
                RtType::BigInteger => ("BigInteger", "NavBigInteger", false),
                RtType::Decimal => ("Decimal", "NavDecimal", false),
                // `abc` and `true` into a Boolean field (corpus:"Test FieldRef Value"/FieldRef_Value_TextIntoBooleanDateGuidOption
                // FieldRef_Value_TextIntoBooleanDateGuidOption).
                RtType::Boolean => ("Boolean", "NavBoolean", false),
                // `abc` into an Option field that has no such member (same test; the split by version is
                // corpus:"LT U Cds Option Tests"/OptionOrdinalValues_FieldRef_Filters).
                // Any text that is not all digits fails, a member name and a blank one too (format-evaluate/format-matrix/
                // corpus:"LT OB Field" `fr_empty`, `fr_sp`, `fr_A` in every OptionBlank_*_Field_Evaluate; corpus:"LT U Cds Option Tests"
                // `fieldref_set_alpha` names a member as well).
                RtType::Option(_) if !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit()) => {
                    return unsupported(format!(
                        "FieldRef.Value := '{s}' on an Option field (an ordinal text is not pinned)"
                    ));
                }
                RtType::Option(_) => ("Option", "NavOption", true),
                _ => ("", "", false),
            };
            // A text of letters into a Date field: the date format error with code Evaluate:Conversion from BC 28,
            // a conversion error before (corpus:"Test FieldRef Value"/FieldRef_Value_TextIntoBooleanDateGuidOption,
            // `Date Field := abc`); the field keeps its value.
            if letters && matches!(fty, RtType::Date) {
                return Err(al_builtins::fieldref_variant_cells::temporal_value_error(
                    "NavText", s, fty, from28,
                ));
            }
            if !ty.is_empty() && (letters || s.is_empty() || ty == "Option") {
                if s.is_empty() && !empty_pinned {
                    return unsupported(format!("FieldRef.Value := '' on a {ty} field (not pinned)"));
                }
                let gate = if ty == "Option" {
                    al_version::Gate::OptionFieldRefSetEvaluateErrorFrom28
                } else {
                    al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28
                };
                let (message, code) = if self.has(gate) {
                    (
                        format!("The value \"{s}\" can't be evaluated into type {ty}."),
                        "Evaluate:Format",
                    )
                } else {
                    (format!("The type {nav} is unknown."), "NotSupportedType")
                };
                return Err(al_builtins::native::Signal::Error(Box::new(
                    al_builtins::native::AlError {
                        message,
                        code: code.into(),
                        ..Default::default()
                    },
                )));
            }
        }
        match al_builtins::fieldref_value_text::variant_into_text_field(v, fty, self) {
            Some(r) => r,
            None => ops::convert(v.clone(), fty),
        }
    }
}

impl Session {
    /// The facts of a `FieldRef.Value` write into the field at `pos` of `rec` that
    /// `fieldref_variant_cells::integer_into_date_field` reads: how lowering saw the value (`written`); whether
    /// the field is Normal (`stored`: al-sema `lower/tables.rs` stores no FlowField or FlowFilter) and outside the primary
    /// key, of a non-temporary record of the session's company, as the Date field of every cell is
    /// (FvcIntegerIntoDateRecordStates.al:59-121, FvcIntegerIntoDateAssertError.al:34-48); and the frame the write runs in.
    fn integer_into_date_write(
        &self,
        rec: &crate::records::Rec,
        t: &TableDef,
        pos: usize,
        written: Option<al_builtins::fieldref_variant_cells::WrittenArg>,
    ) -> al_builtins::fieldref_variant_cells::FieldWrite {
        use al_builtins::fieldref_variant_cells::{FieldWrite, WriteFrame};
        let r = rec.borrow();
        let in_key = t.keys.first().is_some_and(|k| k.contains(&pos));
        let field = (t.fields[pos].stored, in_key, r.temporary, r.company.is_none()) == (true, false, false, true);
        let frame = match (self.own_used_try_alone(), self.own_lone_assert_alone()) {
            (true, false) => Some(WriteFrame::UsedTry),
            (false, true) => Some(WriteFrame::AssertError),
            _ => None,
        };
        FieldWrite {
            written,
            measured_field: field,
            frame,
        }
    }

    /// The write runs directly in the body of a TryFunction whose result its caller uses (`in_own_used_try`, which
    /// requires no asserterror running), and that TryFunction is the one trap running: one used TryFunction, none set
    /// aside (`tx.set_aside_tries`), no other TryFunction on the call stack, and no `Codeunit.Run` whose result is used
    /// (`tx.guarded_runs`). Every cell has exactly one trap
    /// (FvcIntegerIntoDateRecordStates.al:39-47, FvcTemporalIntoNumberPlaces.al:787-815).
    fn own_used_try_alone(&self) -> bool {
        (
            self.in_own_used_try(),
            self.tx.used_tries.len(),
            self.tx.set_aside_tries,
            self.try_functions_on_stack(),
            self.tx.guarded_runs.len(),
        ) == (true, 1, 0, 1, 0)
    }

    /// The write is the one statement of an `asserterror` ([`lone_write`]; `Session::lone_assert` holds the depth of
    /// that asserterror while its body runs), run in the frame that opened it (`tx.assert_frames` holds the call depth
    /// each asserterror opened at), and that asserterror is the one trap running: no other asserterror, no used
    /// TryFunction, no TryFunction on the call stack, no `Codeunit.Run` whose result is used. Every cell writes so in its
    /// test method
    /// (FvcIntegerIntoDateAssertError.al:48, :115).
    fn own_lone_assert_alone(&self) -> bool {
        let depth = self.tx.assert_frames.last().copied();
        (
            self.lone_assert,
            depth,
            self.used_try_running(),
            self.try_functions_on_stack(),
            self.tx.guarded_runs.len(),
        ) == (Some(1), Some(self.call_stack.len()), false, 0, 0)
            && self.tx.assert_frames.len() == 1
    }

    /// How many routines on the call stack are TryFunctions, their result used or not. It walks the whole call stack, so
    /// it runs only for the one pair it serves, an Integer of 0, 1 or 31 written into a Date field: keep it off hot paths.
    fn try_functions_on_stack(&self) -> usize {
        (self.frames.iter().zip(&self.call_stack))
            .filter(|(o, c)| self.engine.routine_facts(**o, c.routine).is_try)
            .count()
    }
}

/// An `asserterror` body that is one `FieldRef.Value` write and nothing else, as each cell of corpus PR 1984 writes it
/// (`asserterror FR0.Value(X);`, FvcIntegerIntoDateAssertError.al:48; `asserterror FR0.Value := X;`, :115). A
/// `begin ... end` body writes through `FieldRef.Value#1` (al-sema
/// `plain_fieldref_value_writes`), which `integer_into_date_field` does not answer.
pub(crate) fn lone_write(body: &[crate::ir::Stmt]) -> bool {
    use crate::ir::{Expr, Stmt};
    matches!(
        sole_statement(body),
        Some(Stmt::Expr(Expr::Builtin { id, .. })) if id.written_base() == al_builtins::builtin_id::ids::FIELDREF_VALUE_1
    )
}

/// The one statement of `body`, when it holds one and nothing else. Lowering's position markers are no statement.
pub(crate) fn sole_statement(body: &[crate::ir::Stmt]) -> Option<&crate::ir::Stmt> {
    let mut real = body.iter().filter(|s| !matches!(s, crate::ir::Stmt::Pos(_)));
    match (real.next(), real.next()) {
        (one, None) => one,
        _ => None,
    }
}
