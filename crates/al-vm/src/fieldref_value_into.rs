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
        if let Some(r) = self.typed_boolean_write(rec, t, pos, v, written) {
            return r;
        }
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
    /// What `FieldRef.Value := X` and `FieldRef.Validate(X)` write for a Boolean `X` that lowering saw as a typed local
    /// (`written`), into a field of another type (`typed_boolean_into_field`, which names the pins): a Normal field outside the
    /// primary key, of a non-temporary record of the session's company, in an en-US session, as in every cell
    /// (corpus:"LT FRC Probe"/CellBool). `FieldRef.Value(X)` is the same call as the assignment
    /// (corpus:"LT VRO Option Tests"/Write_RecordMember_TryFunction_Value), and so is `Validate := X`
    /// (corpus:"Probe Property Assign Forms"/Y36_RecordRef_Other_AssignForms). `None` for every other write: converted as
    /// before. A FieldRef of `KeyRef.FieldIndex` never comes here with `written` (`fieldref_op`).
    ///
    /// The error frame is no fact here, unlike in [`Session::integer_into_date_write`]: the Date errors and the BC 28 Guid
    /// error are what every other Boolean write raises in every frame too. Only the BC 27 Guid error differs, and there the
    /// other text (of a NavVariant) is wrong for a typed value.
    pub(crate) fn typed_boolean_write(
        &self,
        rec: &crate::records::Rec,
        t: &TableDef,
        pos: usize,
        v: &Value,
        written: Option<al_builtins::fieldref_variant_cells::WrittenArg>,
    ) -> Option<Result<Value, Signal>> {
        use al_builtins::fieldref_variant_cells::{WrittenArg, typed_boolean_into_field};
        let (Value::Boolean(b), Some(WrittenArg::FieldRefBoolean)) = (v, written) else {
            return None;
        };
        let f = &t.fields[pos];
        let record = {
            let r = rec.borrow();
            !r.temporary && r.company.is_none()
        };
        let measured = record
            && f.stored
            && f.id < 2_000_000_000
            && !t.keys[0].contains(&pos)
            && self.global_language() == 1033
            && self.boolean_member_measured(t, pos, *b);
        let from28 = self.has(al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28);
        measured.then(|| typed_boolean_into_field(*b, &f.ty, from28))?
    }

    /// Whether the field at `pos` is no Option field, or one as in the cells of a Boolean (the Option A,B,C of
    /// corpus:table:"LT FRC Row"): without captions, and its member of the ordinal of `b` exists and is not blank.
    pub(crate) fn boolean_member_measured(&self, t: &TableDef, pos: usize, b: bool) -> bool {
        let RtType::Option(members) = &t.fields[pos].ty else {
            return true;
        };
        self.option_without_captions(t, pos) && members.get(usize::from(b)).is_some_and(|m| !m.trim().is_empty())
    }

    /// The facts of a `FieldRef.Value` write into the field at `pos` of `rec` that
    /// `fieldref_variant_cells::integer_into_date_field` reads: how lowering saw the value (`written`); whether
    /// the field is Normal (`stored`: al-sema `lower/tables.rs` stores no FlowField or FlowFilter), of a
    /// non-temporary record of the session's company, as the Date field of every cell is
    /// (FvcIntegerIntoDateRecordStates.al:59-121, FvcIntegerIntoDateAssertError.al:34-48, FvcIntegerIntoSecondaryKeyDate.al:40-56,
    /// and the tables of the other key cells), outside the primary key or in one of a layout with a cell
    /// ([`measured_primary_key`]) without an InitValue of its own; and the frame the write runs in.
    fn integer_into_date_write(
        &self,
        rec: &crate::records::Rec,
        t: &TableDef,
        pos: usize,
        written: Option<al_builtins::fieldref_variant_cells::WrittenArg>,
    ) -> al_builtins::fieldref_variant_cells::FieldWrite {
        use al_builtins::fieldref_variant_cells::{FieldWrite, WriteFrame};
        let r = rec.borrow();
        let schema = self.engine.program.objects[t.object as usize].table.as_ref();
        // A Date of the primary key is served in a layout with a cell. The record state is no fact: a key changed after the read
        // and an InitValue on another field give the same answer (corpus PR 2569, FvcIntegerIntoPkDateStates.al:147-425). An
        // InitValue on the Date field itself has no cell and is refused. A Date outside the primary key needs neither.
        let no_init_value = |s: &al_ir::Table| s.fields.get(pos).is_some_and(|f| f.init_text.is_none());
        let key =
            !t.keys[0].contains(&pos) || schema.is_some_and(|s| measured_primary_key(t, s, pos) && no_init_value(s));
        let field = (t.fields[pos].stored, r.temporary, r.company.is_none()) == (true, false, true);
        let frame = match (self.own_used_try_alone(), self.own_lone_assert_alone()) {
            (true, false) => Some(WriteFrame::UsedTry),
            (false, true) => Some(WriteFrame::AssertError),
            _ => None,
        };
        FieldWrite {
            written,
            measured_field: key && field,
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

/// Whether the cells of corpus PRs 2220 (at c697211c), 2259 (at 902c51a2), 2273 (at 588ca7c1) and 2276 (at
/// 728e01ec) have the layout of the primary key of `t` that
/// holds the Date field `i`: the place of the field in a primary key the table itself declares, the properties of that key, the
/// types of its other fields, and every secondary key of the table. Any other layout is refused. The record state, the route to
/// the field and the order of the steps are no fact: those PRs vary them, and no cell answers differently.
fn measured_primary_key(t: &TableDef, schema: &al_ir::Table, i: usize) -> bool {
    let own = |f: usize, ty: &RtType| own_field(t, schema, f, ty);
    let place = |k: usize| {
        let key = &schema.keys[k];
        let integers = key.iter().all(|&f| f == i || own(f, &RtType::Integer));
        (key.iter().position(|&f| f == i).filter(|_| integers)).map(|at| (at + 1, key.len()))
    };
    let pk = match schema.key_props.first().map_or(&[][..], Vec::as_slice) {
        [] => PrimaryKey::Plain,
        p @ [_] if has_key_prop(p, "Clustered", "true") => PrimaryKey::Clustered,
        p @ [_] if has_key_prop(p, "Clustered", "false") => PrimaryKey::NotClustered,
        p @ [_, _] if has_key_prop(p, "Clustered", "true") && measured_sum(&sum_types(t, schema, p)) => {
            PrimaryKey::OneProperty
        }
        p @ [_, _] if has_key_prop(p, "Clustered", "true") && has_key_prop(p, "MaintainSiftIndex", "false") => {
            PrimaryKey::OneProperty
        }
        _ => return false,
    };
    // A secondary key: its fields other than the Date are outside the primary key, as in every cell.
    let secondary = |k: usize| {
        let key = schema.keys[k].as_slice();
        if key.iter().any(|f| *f != i && schema.keys[0].contains(f)) {
            return Secondary::Other;
        }
        let integers = (!key.contains(&i) && key.iter().all(|&f| own(f, &RtType::Integer))).then_some(key.len());
        let declared = schema.key_declared_in.get(k) == Some(&Some(t.object));
        let clustered = |p: &[(String, String)]| declared && has_key_prop(p, "Clustered", "true");
        match (
            place(k),
            integers,
            schema.key_props.get(k).map_or(&[][..], Vec::as_slice),
        ) {
            (Some(at), _, _) if crate::decimal_column::plain_secondary_key(t, schema, k) => Secondary::Date(at),
            (None, Some(1), _) if crate::decimal_column::plain_secondary_key(t, schema, k) => Secondary::Integer,
            (None, Some(1 | 2), p @ [_]) if clustered(p) => Secondary::ClusteredIntegers,
            (None, Some(1), p @ [_, _]) if clustered(p) && sum_types(t, schema, p) == [Some(&RtType::Decimal)] => {
                Secondary::ClusteredIntegers
            }
            _ => Secondary::Other,
        }
    };
    let secondaries: Vec<Secondary> = (1..schema.keys.len()).map(secondary).collect();
    if (schema.key_declared_in.first(), t.keys[0] == schema.keys[0]) != (Some(&Some(t.object)), true) {
        return false;
    }
    let Some(place) = place(0) else { return false };
    matches!(
        (pk, place, secondaries.as_slice()),
        // Alone (2220: FvcIntegerIntoPrimaryKeyDate.al:163-532; 2273: FvcIntegerIntoPkDateStoredRows.al:257-3827; 2276:
        // FvcIntegerIntoPkDateKeyRouteWrites.al:261-2103, :4026-6309).
        (PrimaryKey::Clustered, (1, 1), [])
        // Alone beside a key on an Integer (2273: FvcIntegerIntoPkDateStoredRows.al:3854-7762; 2276:
        // FvcIntegerIntoPkDateKeyRouteWrites.al:2130-4023).
        | (PrimaryKey::Clustered, (1, 1), [Secondary::Integer])
        // Second of two, alone in a secondary key, and beside it a key on an Integer (2259:
        // FvcIntegerIntoPrimaryKeyDateRoutes.al:1000-2749, 2273: FvcIntegerIntoPkDateOtherWrites.al:3003-4944).
        | (PrimaryKey::Clustered, (2, 2), [Secondary::Date((1, 1)), Secondary::Integer])
        // Second and first of two (2220: FvcIntegerIntoPrimaryKeyDate.al:535-904, FvcIntegerIntoDateKeyShapes.al:3766-4135).
        | (PrimaryKey::Clustered, (2, 2) | (1, 2), [])
        // Each place of three, third of four (2259: FvcIntegerIntoDateMoreKeyShapes.al:552-1293, 2273:
        // FvcIntegerIntoPkDateOtherWrites.al:537-1278).
        | (PrimaryKey::Clustered, (1..=3, 3) | (3, 4), [])
        // Second of two, and alone in a secondary key (2220: FvcIntegerIntoDateKeyShapes.al:4138-4507).
        | (PrimaryKey::Clustered, (2, 2), [Secondary::Date((1, 1))])
        // First of two, and alone in a secondary key or second in one of two (2259: FvcIntegerIntoDateMoreKeyShapes.al:1296-1665,
        // 2273: FvcIntegerIntoPkDateOtherWrites.al:1281-1650).
        | (PrimaryKey::Clustered, (1, 2), [Secondary::Date((1, 1) | (2, 2))])
        // Alone and second of two, not clustered. Beside a clustered key of one Integer (2220:
        // FvcIntegerIntoDateKeyShapes.al:4510-4879; 2259: FvcIntegerIntoDateMoreKeyShapes.al:1854-2037 and 2273:
        // FvcIntegerIntoPkDateOtherWrites.al:1653-1836), of two, or of one with SumIndexFields (2273:
        // FvcIntegerIntoPkDateKeyProperties.al:660-2145).
        | (PrimaryKey::NotClustered, (1, 1) | (2, 2), [Secondary::ClusteredIntegers])
        // Alone with one more property (2259: FvcIntegerIntoDateMoreKeyShapes.al:2040-2409; 2273:
        // FvcIntegerIntoPkDateOtherWrites.al:1839-2208 and FvcIntegerIntoPkDateKeyProperties.al:2148-4005).
        | (PrimaryKey::OneProperty, (1, 1), [])
        // Alone and second of two without a property (2273: FvcIntegerIntoPkDateKeyProperties.al:4008-4749).
        | (PrimaryKey::Plain, (1, 1) | (2, 2), [])
    )
}

/// The properties of a primary key the cells of [`measured_primary_key`] have.
enum PrimaryKey {
    /// No property written.
    Plain,
    /// `Clustered = true` and nothing else.
    Clustered,
    /// `Clustered = false` and nothing else.
    NotClustered,
    /// `Clustered = true` with the `SumIndexFields` of [`measured_sum`], or with `MaintainSiftIndex = false`.
    OneProperty,
}

/// A secondary key of a table of [`measured_primary_key`].
enum Secondary {
    /// It holds the Date field, at this place of this many fields, and has no properties.
    Date((usize, usize)),
    /// One Integer field and no properties.
    Integer,
    /// `Clustered = true`, of one or two Integer fields and with nothing else, or of one with `SumIndexFields` of one Decimal
    /// field.
    ClusteredIntegers,
    /// A key no cell has.
    Other,
}

/// Whether field `f` is one of type `ty` that the table `t` itself declares.
fn own_field(t: &TableDef, schema: &al_ir::Table, f: usize, ty: &RtType) -> bool {
    (schema.fields.get(f)).is_some_and(|x| x.ty == *ty && x.declared_in == Some(t.object))
}

/// The types of the fields `SumIndexFields` of the key properties `props` names, in order, `None` for a name that is no field of
/// the table's own; empty without the property.
fn sum_types<'a>(t: &TableDef, schema: &'a al_ir::Table, props: &[(String, String)]) -> Vec<Option<&'a RtType>> {
    let sum = props.iter().find(|(n, _)| n.eq_ignore_ascii_case("SumIndexFields"));
    let field = |name: &str| {
        let name = name.trim().trim_matches('"');
        let f = schema.fields.iter().find(|f| f.name.eq_ignore_ascii_case(name))?;
        (f.declared_in == Some(t.object)).then_some(&f.ty)
    };
    sum.map(|(_, v)| v.split(',').map(field).collect()).unwrap_or_default()
}

/// Whether a cell has a primary key with sums of these types: one Decimal (corpus PR 2259:
/// FvcIntegerIntoDateMoreKeyShapes.al:247-261), one, two or three Integers, one BigInteger, one Duration (corpus PR 2273:
/// FvcIntegerIntoPkDateKeyProperties.al, the tables :143-225).
fn measured_sum(types: &[Option<&RtType>]) -> bool {
    matches!(
        types,
        [Some(
            RtType::Decimal | RtType::Integer | RtType::BigInteger | RtType::Duration
        )] | [Some(RtType::Integer), Some(RtType::Integer)]
            | [Some(RtType::Integer), Some(RtType::Integer), Some(RtType::Integer)]
    )
}

/// Whether the key properties `props` hold `name` with the value `value`.
fn has_key_prop(props: &[(String, String)], name: &str, value: &str) -> bool {
    (props.iter()).any(|(n, v)| n.eq_ignore_ascii_case(name) && v.trim().eq_ignore_ascii_case(value))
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
