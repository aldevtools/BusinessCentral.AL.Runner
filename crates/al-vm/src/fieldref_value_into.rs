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
    ) -> Result<Value, Signal> {
        let from28 = self.has(al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28);
        // The facts are read only for the one pair `integer_into_date_field` answers.
        if let (Value::Integer(_), RtType::Date) = (v, fty) {
            let write = self.integer_into_date_write(rec, t, pos);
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
        if let Some(r) = self.variant_into_field_cells(t, pos, v, false)? {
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
    /// `fieldref_variant_cells::integer_into_date_field` reads: how lowering saw the value (`Session::written_arg`); whether
    /// the field is Normal (`stored`: al-sema `lower/tables.rs` stores no FlowField or FlowFilter), of a
    /// non-temporary record of the session's company, as the Date field of every cell is
    /// (FvcIntegerIntoDateRecordStates.al:59-121, FvcIntegerIntoDateAssertError.al:34-48, FvcIntegerIntoSecondaryKeyDate.al:40-56,
    /// and the tables of the other key cells), and outside the primary key or in a measured shape of it
    /// ([`measured_primary_key`]); and the frame the write runs in.
    fn integer_into_date_write(
        &self,
        rec: &crate::records::Rec,
        t: &TableDef,
        pos: usize,
    ) -> al_builtins::fieldref_variant_cells::FieldWrite {
        use al_builtins::fieldref_variant_cells::{FieldWrite, WriteFrame};
        let r = rec.borrow();
        let schema = self.engine.program.objects[t.object as usize].table.as_ref();
        let key = !t.keys[0].contains(&pos) || schema.is_some_and(|s| measured_primary_key(t, s, pos));
        let field = (t.fields[pos].stored, key, r.temporary, r.company.is_none()) == (true, true, false, true);
        let frame = match (self.own_used_try_alone(), self.own_lone_assert_alone()) {
            (true, false) => Some(WriteFrame::UsedTry),
            (false, true) => Some(WriteFrame::AssertError),
            _ => None,
        };
        FieldWrite {
            written: self.written_arg,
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

/// Whether the Date field `i` of the primary key of `t` is in a key shape a cell of corpus PR 2220 or 2259 (at 902c51a2) has: the
/// place of the field in a primary key the table itself declares, the properties of that key, the types of its other fields, and
/// every secondary key of the table. The current key, the record state and the route to the field are no facts: corpus PR 2259
/// measured four record states under two current keys, and `KeyIndex` and a KeyRef next to `Field`
/// (FvcIntegerIntoPrimaryKeyDateRoutes.al).
///
/// Every other shape is refused. Corpus PR 2273 (open, at b49a3a0e, no readings yet) probes some of them
/// (FvcIntegerIntoPkDateKeyProperties.al); the entry's `probe` text says which.
fn measured_primary_key(t: &TableDef, schema: &al_ir::Table, i: usize) -> bool {
    let place = |k: usize| {
        let key = &schema.keys[k];
        let integers = (key.iter()).all(|&f| f == i || own_field(t, schema, f, &RtType::Integer));
        (key.iter().position(|&f| f == i).filter(|_| integers)).map(|at| (at + 1, key.len()))
    };
    let pk = match schema.key_props.first().map_or(&[][..], Vec::as_slice) {
        p @ [_] if has_key_prop(p, "Clustered", "true") => PrimaryKey::Clustered,
        p @ [_] if has_key_prop(p, "Clustered", "false") => PrimaryKey::NotClustered,
        p @ [_, _] if has_key_prop(p, "Clustered", "true") && one_decimal_sum_field(t, schema, p) => {
            PrimaryKey::OneProperty
        }
        p @ [_, _] if has_key_prop(p, "Clustered", "true") && has_key_prop(p, "MaintainSiftIndex", "false") => {
            PrimaryKey::OneProperty
        }
        _ => return false,
    };
    // A secondary key: its fields other than the Date are outside the primary key, as `N` of every cell is.
    let secondary = |k: usize| {
        let key = schema.keys[k].as_slice();
        if key.iter().any(|f| *f != i && schema.keys[0].contains(f)) {
            return Secondary::Other;
        }
        let plain = crate::decimal_column::plain_secondary_key(t, schema, k);
        let one_integer = matches!(key, [f] if own_field(t, schema, *f, &RtType::Integer));
        let own = schema.key_declared_in.get(k) == Some(&Some(t.object));
        let props = schema.key_props.get(k).map_or(&[][..], Vec::as_slice);
        match (place(k), props) {
            (Some(at), _) if plain => Secondary::Date(at),
            (None, _) if plain && one_integer => Secondary::Integer,
            (None, [_]) if own && one_integer && has_key_prop(props, "Clustered", "true") => {
                Secondary::ClusteredInteger
            }
            _ => Secondary::Other,
        }
    };
    let secondaries: Vec<Secondary> = (1..schema.keys.len()).map(secondary).collect();
    let declared = (schema.key_declared_in.first(), t.keys[0] == schema.keys[0]) == (Some(&Some(t.object)), true);
    declared
        && matches!(
            (pk, place(0), secondaries.as_slice()),
            // Alone, second and first of two (2220: FvcIntegerIntoPrimaryKeyDate.al:163-904, FvcIntegerIntoDateKeyShapes.al:3766-4135).
            (PrimaryKey::Clustered, Some((1, 1) | (2, 2) | (1, 2)), [])
            // Each place of three, third of four (2259: FvcIntegerIntoDateMoreKeyShapes.al:552-1293).
            | (PrimaryKey::Clustered, Some((1..=3, 3) | (3, 4)), [])
            // Second of two, and alone in a secondary key (2220: FvcIntegerIntoDateKeyShapes.al:4138-4507), also with a key on an
            // Integer beside it (2259: the state cells, FvcIntegerIntoPrimaryKeyDateRoutes.al:63-80, :1000-2749).
            | (PrimaryKey::Clustered, Some((2, 2)), [Secondary::Date((1, 1))] | [Secondary::Date((1, 1)), Secondary::Integer])
            // First of two, and alone in a secondary key (2259: FvcIntegerIntoDateMoreKeyShapes.al:1296-1479) or second in one of two
            // (:1482-1665).
            | (PrimaryKey::Clustered, Some((1, 2)), [Secondary::Date((1, 1) | (2, 2))])
            // Beside a clustered key on an Integer: alone (2220: FvcIntegerIntoDateKeyShapes.al:4510-4879) and second of two (2259:
            // FvcIntegerIntoDateMoreKeyShapes.al:1854-2037).
            | (PrimaryKey::NotClustered, Some((1, 1) | (2, 2)), [Secondary::ClusteredInteger])
            // Alone (2259: the same file :2040-2409).
            | (PrimaryKey::OneProperty, Some((1, 1)), [])
        )
}

/// The properties of a primary key the cells of [`measured_primary_key`] have.
enum PrimaryKey {
    /// `Clustered = true` and nothing else.
    Clustered,
    /// `Clustered = false` and nothing else.
    NotClustered,
    /// `Clustered = true` with `SumIndexFields` of one Decimal field, or with `MaintainSiftIndex = false`.
    OneProperty,
}

/// A secondary key of a table of [`measured_primary_key`].
enum Secondary {
    /// It holds the Date field, at this place of this many fields, and has no properties.
    Date((usize, usize)),
    /// One Integer field and no properties.
    Integer,
    /// One Integer field, `Clustered = true` and nothing else.
    ClusteredInteger,
    /// A key no cell has.
    Other,
}

/// Whether field `f` is one of type `ty` that the table `t` itself declares.
fn own_field(t: &TableDef, schema: &al_ir::Table, f: usize, ty: &RtType) -> bool {
    (schema.fields.get(f)).is_some_and(|x| x.ty == *ty && x.declared_in == Some(t.object))
}

/// Whether the key properties `props` hold `SumIndexFields` with one Decimal field of the table, as `Amount` of
/// FvcIntegerIntoDateMoreKeyShapes.al:247-261 (corpus PR 2259 at 902c51a2).
fn one_decimal_sum_field(t: &TableDef, schema: &al_ir::Table, props: &[(String, String)]) -> bool {
    let Some((_, sum)) = props.iter().find(|(n, _)| n.eq_ignore_ascii_case("SumIndexFields")) else {
        return false;
    };
    // The text of two fields, joined by a comma, is no field's name.
    let name = sum.trim().trim_matches('"');
    let field = schema.fields.iter().position(|f| f.name.eq_ignore_ascii_case(name));
    field.is_some_and(|f| own_field(t, schema, f, &RtType::Decimal))
}

/// Whether the key properties `props` hold `name` with the value `value`.
fn has_key_prop(props: &[(String, String)], name: &str, value: &str) -> bool {
    (props.iter()).any(|(n, v)| n.eq_ignore_ascii_case(name) && v.trim().eq_ignore_ascii_case(value))
}

/// An `asserterror` body that is one `FieldRef.Value` write and nothing else, as each cell of corpus PR 1984 writes it
/// (`asserterror FR0.Value(X);`, FvcIntegerIntoDateAssertError.al:48; `asserterror FR0.Value := X;`, :115). Lowering's
/// position markers are no statement; a `begin ... end` body writes through `FieldRef.Value#1` (al-sema
/// `plain_fieldref_value_writes`), which `integer_into_date_field` does not answer.
pub(crate) fn lone_write(body: &[crate::ir::Stmt]) -> bool {
    use crate::ir::{Expr, Stmt};
    let mut real = body.iter().filter(|s| !matches!(s, Stmt::Pos(_)));
    matches!(
        (real.next(), real.next()),
        (Some(Stmt::Expr(Expr::Builtin { id, .. })), None)
            if id.written_base() == al_builtins::builtin_id::ids::FIELDREF_VALUE_1
    )
}
