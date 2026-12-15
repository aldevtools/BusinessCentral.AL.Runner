//! `FieldRef.Value := V`: the value converted into the field's type, or the error BC raises (moved out of `refs.rs`).

mod key_states;

use crate::Session;
use al_builtins::fieldref_variant_cells::MeasuredWrites;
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
        route: FieldRoute,
        fty: &RtType,
        v: &Value,
    ) -> Result<Value, Signal> {
        let from28 = self.has(al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28);
        // The facts are read only for the one pair `integer_into_date_field` answers.
        if let (Value::Integer(_), RtType::Date) = (v, fty) {
            let write = self.integer_into_date_write(rec, t, pos, route);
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
    /// and the tables of the other key cells), and which writes the cells of that field have: outside the primary key all
    /// twelve, in it those of its key shape ([`primary_key_cells`]), by the `route` to the field and the state of the
    /// record; and the frame the write runs in.
    fn integer_into_date_write(
        &self,
        rec: &crate::records::Rec,
        t: &TableDef,
        pos: usize,
        route: FieldRoute,
    ) -> al_builtins::fieldref_variant_cells::FieldWrite {
        use al_builtins::fieldref_variant_cells::{FieldWrite, WriteFrame};
        let r = rec.borrow();
        let schema = self.engine.program.objects[t.object as usize].table.as_ref();
        let writes = if t.keys[0].contains(&pos) {
            schema.and_then(|s| primary_key_cells(t, s, pos)?.writes(t, s, &r, pos, route))
        } else {
            Some(MeasuredWrites::All)
        };
        let field = (t.fields[pos].stored, r.temporary, r.company.is_none()) == (true, false, true);
        let frame = match (self.own_used_try_alone(), self.own_lone_assert_alone()) {
            (true, false) => Some(WriteFrame::UsedTry),
            (false, true) => Some(WriteFrame::AssertError),
            _ => None,
        };
        FieldWrite {
            written: self.written_arg,
            measured: writes.filter(|_| field),
            frame,
        }
    }

    /// The `FieldRef` call just made is the failed first write of corpus PR 2276's cell with two
    /// (FvcIntegerIntoPkDateKeyRouteWrites.al:4830-5391): `FR.Value := X`, X the typed Integer 1, in a used TryFunction.
    pub(crate) fn first_of_two_date_writes(&self, method: &str, args: &[Value]) -> bool {
        use al_builtins::fieldref_variant_cells::WrittenArg::FieldRefValueAssignInteger as Assign;
        method == "Value"
            && matches!(args, [Value::Integer(1)])
            && self.written_arg == Some(Assign)
            && self.own_used_try_alone()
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

/// What the cells of corpus PRs 2220 (at c697211c), 2259 (at 902c51a2), 2273 (open, at 46a8f720, asserted, green in run
/// 49407839671) and 2276 (open, at 71073498, asserted, green in run 49417345822) measured for the key shape the Date field `i` of
/// the primary key of `t` is in: the place of the field in a primary key the table itself declares, the properties of that key, the
/// types of its other fields, and every secondary key of the table. `None` for any other shape: refused.
fn primary_key_cells(t: &TableDef, schema: &al_ir::Table, i: usize) -> Option<KeyCells> {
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
        _ => return None,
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
        return None;
    }
    match (pk, place(0)?, secondaries.as_slice()) {
        // Alone: opened (2220: FvcIntegerIntoPrimaryKeyDate.al:163-532; through the key, 2259:
        // FvcIntegerIntoPrimaryKeyDateRoutes.al:208-589 and 2273: FvcIntegerIntoPkDateOtherWrites.al:2211-2592), and in every other
        // state (2273: FvcIntegerIntoPkDateStoredRows.al:257-3827; 2276: FvcIntegerIntoPkDateKeyRouteWrites.al:261-2103 the other
        // six writes of each key route, and :4026-6309 `FieldIndex`, a second write and a FieldRef taken before the read).
        (PrimaryKey::Clustered, (1, 1), []) => Some(KeyCells::AloneInEveryState),
        // Alone beside a key on an Integer (2273: FvcIntegerIntoPkDateStoredRows.al:3854-7762; 2276:
        // FvcIntegerIntoPkDateKeyRouteWrites.al:2130-4023).
        (PrimaryKey::Clustered, (1, 1), [Secondary::Integer]) => Some(KeyCells::AloneBesideKey),
        // Second of two, alone in a secondary key, and beside it a key on an Integer (2259:
        // FvcIntegerIntoPrimaryKeyDateRoutes.al:1000-2749, 2273: FvcIntegerIntoPkDateOtherWrites.al:3003-4944).
        (PrimaryKey::Clustered, (2, 2), [Secondary::Date((1, 1)), Secondary::Integer]) => Some(KeyCells::States),
        // Second of three, through the field (2259: FvcIntegerIntoDateMoreKeyShapes.al:739-922) and through the key
        // (FvcIntegerIntoPrimaryKeyDateRoutes.al:592-973), both also 2273: FvcIntegerIntoPkDateOtherWrites.al:723-906, :2595-2976.
        (PrimaryKey::Clustered, (2, 3), []) => Some(KeyCells::OpenedByEveryRoute),
        // Second and first of two (2220: FvcIntegerIntoPrimaryKeyDate.al:535-904, FvcIntegerIntoDateKeyShapes.al:3766-4135).
        (PrimaryKey::Clustered, (2, 2) | (1, 2), [])
        // First and third of three, third of four (2259: FvcIntegerIntoDateMoreKeyShapes.al:552-1293, 2273:
        // FvcIntegerIntoPkDateOtherWrites.al:537-1278).
        | (PrimaryKey::Clustered, (1 | 3, 3) | (3, 4), [])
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
        | (PrimaryKey::Plain, (1, 1) | (2, 2), []) => Some(KeyCells::Opened),
        _ => None,
    }
}

/// The way AL reached the field of a FieldRef: `RecordRef.Field` (or `FieldIndex`, which [`KeyCells::writes`] tells from it), or
/// `FieldIndex` of a key, a KeyRef variable or `RecordRef.KeyIndex(n)` alike.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum FieldRoute {
    Field,
    Key,
}

impl FieldRoute {
    pub(crate) fn of(fieldref: &al_builtins::value::LibraryValue) -> FieldRoute {
        match fieldref {
            al_builtins::value::LibraryValue::KeyFieldRef(..) => FieldRoute::Key,
            _ => FieldRoute::Field,
        }
    }
}

/// The records and routes the cells of a primary key shape measured, with all twelve writes where nothing else is said.
enum KeyCells {
    /// A RecordRef that only its Open touched, through `RecordRef.Field`.
    Opened,
    /// The same record, through `RecordRef.Field` and through the key.
    OpenedByEveryRoute,
    /// The same, and every other state of [`key_states::Built`] with the primary key current.
    AloneInEveryState,
    /// Every state but the opened one with the secondary key current, through every route; and, with the primary key current, a row
    /// read by FindFirst, through `RecordRef.Field`, with the six writes of [`MeasuredWrites::Six`].
    AloneBesideKey,
    /// Every state but the opened one with either secondary key current, through `RecordRef.Field`.
    States,
}

impl KeyCells {
    /// The writes a cell has for the Date field `date` of `r`, a record of `t`, reached by `route`.
    fn writes(
        self,
        t: &TableDef,
        schema: &al_ir::Table,
        r: &al_builtins::value::RecordState,
        date: usize,
        route: FieldRoute,
    ) -> Option<MeasuredWrites> {
        use FieldRoute::{Field, Key};
        use MeasuredWrites::{All, Six};
        use al_builtins::ref_steps::FailedWrites;
        use key_states::Built;
        // The Id field of the cells: the first primary key field beside the Date, or the table's first Integer in no key where the
        // Date is alone (FvcIntegerIntoPkDateStoredRows.al:257-7762 filter and write no other).
        let in_no_key = |f: &usize| !schema.keys.iter().any(|k| k.contains(f));
        let mut outside = (0..schema.fields.len()).filter(in_no_key);
        let first_outside = outside.find(|&f| own_field(t, schema, f, &RtType::Integer));
        let id = |f: usize| match self {
            KeyCells::States => schema.keys[0].first() == Some(&f),
            _ => first_outside == Some(f),
        };
        let more_cells = route == Field && matches!(self, KeyCells::AloneInEveryState);
        let init_value = schema.fields.iter().any(|f| f.init_text.is_some() || f.init.is_some());
        let built = Built::of(r, date, id, init_value)?;
        let steps = &r.methods.refs;
        let (early, early_key) = steps.taken_early(date);
        match (steps.field_index, steps.failed, early) {
            (false, FailedWrites::None, false) => {}
            // `RecordRef.FieldIndex` (FvcIntegerIntoPkDateKeyRouteWrites.al:4026-4827), a second write after a failed one (:4830-5391)
            // and a FieldRef taken before the read (:5421-6309) have these cells only, each alone.
            (true, FailedWrites::None, false) if matches!(built, Built::Opened | Built::FindFirst) && more_cells => {}
            (false, FailedWrites::MeasuredFirst, false) if built == Built::FindFirst && more_cells => {}
            (false, FailedWrites::None, true)
                if matches!(built, Built::FindFirst | Built::FindSetNext) && more_cells => {}
            _ => return None,
        }
        // No cell takes a KeyRef before the read.
        if route == Key && early_key {
            return None;
        }
        match (self, route, built, r.key) {
            (KeyCells::Opened | KeyCells::OpenedByEveryRoute, Field, Built::Opened, 0) => Some(All),
            (KeyCells::OpenedByEveryRoute, Key, Built::Opened, 0) => Some(All),
            (KeyCells::AloneInEveryState, Field | Key, _, 0) => Some(All),
            (KeyCells::AloneBesideKey, Field, Built::FindFirst, 0) => Some(Six),
            (
                KeyCells::AloneBesideKey,
                Field | Key,
                Built::FindFirst | Built::Get | Built::FindSetNext | Built::NewRecord,
                1,
            ) => Some(All),
            (KeyCells::States, Field, Built::FindFirst | Built::Get | Built::FindSetNext | Built::NewRecord, 1 | 2) => {
                Some(All)
            }
            _ => None,
        }
    }
}

/// The properties of a primary key the cells of [`primary_key_cells`] have.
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

/// A secondary key of a table of [`primary_key_cells`].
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
