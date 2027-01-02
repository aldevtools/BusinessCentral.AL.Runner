//! A value of another type than the field's given to `FieldRef.SetRange`, `FieldRef.SetFilter`, `Record.SetRange` or
//! `Record.SetFilter` from AL code (al-runner issues 8857, 8867, 8868, 8869, 8870): BC converts it into the field's type
//! before it sets the filter, or raises the conversion error (SetFilter without the filter error around it). Lowering (al-sema
//! `setrange_written`) tells the calls apart by how their values are written: a Text into a Guid field raises another error
//! when it is written as a Variant. Only the cells corpus PR 1552 measures convert here
//! (recordref-fieldref/fieldref/SrcSetRangeConvert.al, SrcFilterConvertKinds.al, not yet pinned: assumption
//! setrange-other-type-convert), and, for an Integer, BigInteger or Decimal into a Code or Text field, the further rows of
//! corpus PR 1677 (SrcIntegerIntoCodeShapes.al, open, the same entry; `measured_call`). A value of a pair of types those cells
//! measure and [`Session::other_type_filter`] does not answer is refused in a shape or of a size they do not measure; a cell that passes on the conversion `setrange_filter` and
//! the filter parser give keeps it in the measured shape only (through the same assumption), unless a pin or another
//! assumption covers every shape (`Cell::MainEveryShape`). A Boolean into a Code or Text field has its own entry (al-runner
//! issues 9026 and 9205, assumption setrange-bool-into-text), and a Text or Code into a Guid field in `Record.SetFilter`,
//! `Record.SetRange` and `FieldRef.SetFilter('<>%1' | '>%1')`, from a Text, Code, Label or one `FieldRef.Value()`, has its own (al-runner issue 9656, assumption
//! guid-field-text-filter, corpus PR 2022; `GUID_TEXT_ROWS`). A pair of types without a cell here goes to the table of value and
//! field type (al-builtins `fieldref_convert`), and where that has no answer keeps the conversion.
//! One typed Boolean given to `FieldRef.SetRange(X)` or `FieldRef.SetFilter('%1', X)` is pinned for the six field types of
//! `typed_boolean_into_field` (`typed_boolean_call`); a Boolean in any other shape keeps the answer it had.
//! A text with a letter into a number field raises in more calls than those cells (`no_number`, al-runner issue 9263).

mod no_number;

use crate::Session;
use crate::filter_text_arg::filter_text;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::describe::Describe;
use al_builtins::fieldref_variant_cells::{
    WrittenArg, guid_value_error, nav_of, temporal_value_error, text_evaluate_error,
};
use al_builtins::filter_placeholders::named_values;
use al_builtins::native::Signal;
use al_builtins::value::{LibraryValue, RecordState, RtType, Value};
use rust_decimal::Decimal;
use std::cell::RefCell;
use std::rc::Rc;

/// The entry of the cells of corpus PR 1552.
const ENTRY: Assumption = Assumption::SetRangeOtherTypeConvert;

/// How the values of a call are written (al-sema `setrange_written`).
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Written {
    /// Every value typed.
    Typed,
    /// Every value a Variant.
    Variant,
    /// A Variant and a typed value.
    Mixed,
    /// One value, a `FieldRef.Value()` call.
    FieldRefValue,
    /// Two values: a Variant, then a `FieldRef.Value()` call.
    VariantFieldRefValue,
    /// One value, a Label (`FieldRef.SetFilter` only).
    Label,
    /// One value, a Text, Code or Label (`Record.SetRange` and `Record.SetFilter` only).
    Text,
}

/// The catalog id of `id` and, for an id lowering gives by how the values are written, that.
pub(crate) fn catalog_id(id: &str) -> (&str, Option<Written>) {
    use al_builtins::builtin_id::{BuiltinId, ids};
    // Only the FieldRef SetRange and SetFilter ids are written ids; skip the table search for every other ref call.
    if !id.starts_with("FieldRef.Set") {
        return (id, None);
    }
    let Some(b) = BuiltinId::of(id) else { return (id, None) };
    let written = match b {
        ids::FIELDREF_SETRANGETYPED_1 | ids::FIELDREF_SETFILTERTYPED_1 => Some(Written::Typed),
        ids::FIELDREF_SETRANGEVARIANT_1 | ids::FIELDREF_SETFILTERVARIANT_1 => Some(Written::Variant),
        ids::FIELDREF_SETRANGEMIXED_1 => Some(Written::Mixed),
        ids::FIELDREF_SETRANGEFIELDREFVALUE_1 | ids::FIELDREF_SETFILTERFIELDREFVALUE_1 => Some(Written::FieldRefValue),
        ids::FIELDREF_SETFILTERLABEL_1 => Some(Written::Label),
        _ => None,
    };
    (b.written_base().name(), written)
}

/// The call a value is given to.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Call {
    FieldRefSetRange,
    /// `FieldRef.SetFilter('%1', X)`: the filter text `%1` and one value.
    FieldRefSetFilter,
    /// `FieldRef.SetFilter` with another filter text or more values.
    FieldRefSetFilterOther,
    RecordSetRange,
    RecordSetFilter,
}

/// What a measured cell says of a value of another type than the field's.
enum Cell {
    /// BC converts it into this value or raises this error, where main's conversion gives another answer.
    Convert(Result<Value, Signal>),
    /// BC gives what main's conversion gives (the cell passes on main) in the shape the cells measure, through this entry
    /// (setrange-other-type-convert, or setrange-bool-into-text for a Boolean into a Code or Text field); refused in another.
    Main(Assumption),
    /// Main's answer, pinned in the measured shape of this call: run there without the flag; refused in another.
    MainPinned,
    /// Main's conversion in every shape: pinned there, or run through another assumption entry.
    MainEveryShape,
    /// BC raises this error in the shape the cells of this entry measure; refused in another.
    Raise(Assumption, Signal),
    /// A value of a pair the probe measures, but not this value: refused.
    Unmeasured,
    /// A value of the pair of this entry that its cells do not measure: refused, the message names this entry.
    Refused(Assumption),
    /// An Integer, BigInteger or Decimal whose Format text is longer than the Code field: BC raises this string-length error
    /// in the shapes `Pair::NumberLongerThanCode` measures; refused in another.
    TooLong(Signal),
}

/// What a cell converts, by the shapes its probe measures.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Pair {
    /// A pair of types of corpus PR 1552.
    Pr1552,
    /// An Integer, BigInteger or Decimal of this kind into a Code field (`NUMBER_INTO_CODE`).
    NumberIntoCode(Number),
    /// The same, with a Format text longer than the field (`NUMBER_LONGER_THAN_CODE`).
    NumberLongerThanCode(Number),
    /// An Integer, BigInteger or Decimal of this kind into a Text field (`NUMBER_INTO_TEXT`).
    NumberIntoText(Number),
    /// A Text or Code into a Guid field in a call `GUID_TEXT_ROWS` names (corpus PR 2022).
    GuidText,
    /// A typed Boolean into a field of another type (`Session::typed_boolean_cell`).
    TypedBoolean,
}

/// The kinds and sizes of a number the cells measure (`number_kind`).
#[derive(Clone, Copy, PartialEq, Eq)]
enum Number {
    /// An Integer of 0 to 999,999.
    Integer,
    /// An Integer of -999,999 to -1.
    NegativeInteger,
    /// A BigInteger of -999,999 to 999,999.
    BigInteger,
    /// The BigInteger 123,456,789 (rec_biginteger, fr_biginteger, rec_setfilter_big, fr_setfilter_big, rec_txt_setfilter_big).
    BigInteger123456789,
    /// The BigInteger 123,456,790 (rec_setfilter_big_norow, fr_setfilter_big_norow).
    BigInteger123456790,
    /// A Decimal under 1,000,000 in size with at most two decimals.
    Decimal,
}

/// The kind of the number `v`; `None` for a value that is no number or of a size no cell measures.
fn number_kind(v: &Value) -> Option<Number> {
    match v {
        Value::Integer(n) if (0..1_000_000).contains(n) => Some(Number::Integer),
        Value::Integer(n) if (-999_999..0).contains(n) => Some(Number::NegativeInteger),
        Value::BigInteger(n) if (-999_999..1_000_000).contains(n) => Some(Number::BigInteger),
        Value::BigInteger(123_456_789) => Some(Number::BigInteger123456789),
        Value::BigInteger(123_456_790) => Some(Number::BigInteger123456790),
        Value::Decimal(d) if d.abs() < Decimal::from(1_000_000) && d.scale() <= 2 => Some(Number::Decimal),
        _ => None,
    }
}

/// The facts of the Record or RecordRef a call runs on that the cells read.
#[derive(Clone, Copy, PartialEq, Eq)]
struct State {
    temporary: bool,
    filter_group: i32,
}

/// A table that is not temporary, filter group 0.
const STORED_GROUP_0: State = State {
    temporary: false,
    filter_group: 0,
};
/// A temporary table, filter group 0.
const TEMPORARY_GROUP_0: State = State {
    temporary: true,
    filter_group: 0,
};
/// A table that is not temporary, filter group 1.
const STORED_GROUP_1: State = State {
    temporary: false,
    filter_group: 1,
};
/// A table that is not temporary, filter group 2.
const STORED_GROUP_2: State = State {
    temporary: false,
    filter_group: 2,
};

/// The filter text of a SetFilter call, by the forms the cells measure; `NoText` for a SetRange call.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Filter {
    NoText,
    /// `%1`
    Pct1,
    /// `%1..%2`
    Range,
    /// `<>%1`
    NotEqual,
    /// `>%1`
    Greater,
    /// `%1|%2`
    Or,
    Other,
    /// Not read: no row of a number into a Code or Text field applies to the call.
    NotRead,
}

impl Filter {
    fn of(text: Option<&Value>) -> Filter {
        match filter_text(text).as_str() {
            "%1" => Filter::Pct1,
            "%1..%2" => Filter::Range,
            "<>%1" => Filter::NotEqual,
            ">%1" => Filter::Greater,
            "%1|%2" => Filter::Or,
            _ => Filter::Other,
        }
    }
}

/// A measured call: how it is called, how its values are written, how many there are and its filter text.
#[derive(Clone, Copy, PartialEq, Eq)]
struct CallKey {
    call: Call,
    written: Written,
    values: usize,
    filter: Filter,
}

const fn key(call: Call, written: Written, values: usize, filter: Filter) -> CallKey {
    CallKey {
        call,
        written,
        values,
        filter,
    }
}

/// `Record.SetRange(Field, V)`, one Variant.
const REC_SETRANGE_V: CallKey = key(Call::RecordSetRange, Written::Variant, 1, Filter::NoText);
/// `Record.SetRange(Field, V1, V2)`, two Variants.
const REC_SETRANGE_VV: CallKey = key(Call::RecordSetRange, Written::Variant, 2, Filter::NoText);
/// `Record.SetRange(Field, V, FR.Value())`.
const REC_SETRANGE_V_FRV: CallKey = key(Call::RecordSetRange, Written::VariantFieldRefValue, 2, Filter::NoText);
/// `Record.SetRange(Field, FR.Value())`.
const REC_SETRANGE_FRV: CallKey = key(Call::RecordSetRange, Written::FieldRefValue, 1, Filter::NoText);
/// `Record.SetFilter(Field, '%1', V)`.
const REC_SETFILTER_PCT1_V: CallKey = key(Call::RecordSetFilter, Written::Variant, 1, Filter::Pct1);
/// `Record.SetFilter(Field, '<>%1', V)`.
const REC_SETFILTER_NE_V: CallKey = key(Call::RecordSetFilter, Written::Variant, 1, Filter::NotEqual);
/// `Record.SetFilter(Field, '%1..%2', V1, V2)`.
const REC_SETFILTER_RANGE_VV: CallKey = key(Call::RecordSetFilter, Written::Variant, 2, Filter::Range);
/// `Record.SetFilter(Field, '%1|%2', V1, V2)`.
const REC_SETFILTER_OR_VV: CallKey = key(Call::RecordSetFilter, Written::Variant, 2, Filter::Or);
/// `FieldRef.SetRange(X)`, one typed value.
const FR_SETRANGE_X: CallKey = key(Call::FieldRefSetRange, Written::Typed, 1, Filter::NoText);
/// `FieldRef.SetRange(FR.Value())`.
const FR_SETRANGE_FRV: CallKey = key(Call::FieldRefSetRange, Written::FieldRefValue, 1, Filter::NoText);
/// `FieldRef.SetFilter('%1', X)`, typed.
const FR_SETFILTER_PCT1_X: CallKey = key(Call::FieldRefSetFilter, Written::Typed, 1, Filter::Pct1);
/// `FieldRef.SetFilter('<>%1', X)`, typed.
const FR_SETFILTER_NE_X: CallKey = key(Call::FieldRefSetFilterOther, Written::Typed, 1, Filter::NotEqual);
/// `FieldRef.SetFilter('<>%1', V)`, a Variant.
const FR_SETFILTER_NE_V: CallKey = key(Call::FieldRefSetFilterOther, Written::Variant, 1, Filter::NotEqual);
/// `FieldRef.SetFilter('%1|%2', X1, X2)`, typed.
const FR_SETFILTER_OR_XX: CallKey = key(Call::FieldRefSetFilterOther, Written::Typed, 2, Filter::Or);

/// The calls of a measured row.
#[derive(Clone, Copy)]
enum Shape {
    /// The calls of corpus PR 1552 (`pr1552_call`).
    Pr1552,
    /// These calls.
    Calls(&'static [CallKey]),
}

/// Measured number kinds, in a shape, on a record in a state.
struct Row {
    kinds: &'static [Number],
    shape: Shape,
    state: State,
}

/// Every number kind of corpus PR 1552 (SrcFilterConvertKinds.al:452-686, Int5_Cod .. DecNeg125_Txt: 5, 0, 1.5, 1000.5, -1.25).
const PR1552_KINDS: &[Number] = &[
    Number::Integer,
    Number::NegativeInteger,
    Number::BigInteger,
    Number::Decimal,
];

/// The measured rows of a number into a Code field: every (kind, shape, record state) a cell measures; every other one is
/// refused. The cells are SrcIntegerIntoCodeShapes.al of corpus PR 1677 unless said otherwise.
const NUMBER_INTO_CODE: &[Row] = &[
    // Corpus PR 1552 on every route it measures; ValueKinds rec_negative, fr_negative, rec_decimal, fr_decimal run on two of
    // them.
    Row {
        kinds: PR1552_KINDS,
        shape: Shape::Pr1552,
        state: STORED_GROUP_0,
    },
    // ValueKinds rec_biginteger, fr_biginteger: 123456789.
    Row {
        kinds: &[Number::BigInteger123456789],
        shape: Shape::Calls(&[REC_SETRANGE_V, FR_SETRANGE_X]),
        state: STORED_GROUP_0,
    },
    // ExtraRecordShapes1 rec_setfilter_big, rec_setfilter_big_norow; ExtraFieldRefShapes fr_setfilter_big,
    // fr_setfilter_big_norow: 123456789 and 123456790.
    Row {
        kinds: &[Number::BigInteger123456789, Number::BigInteger123456790],
        shape: Shape::Calls(&[REC_SETFILTER_PCT1_V, FR_SETFILTER_PCT1_X]),
        state: STORED_GROUP_0,
    },
    // RecordForms, FieldRefForms, FieldRefValueAsValue, ExtraRecordShapes1 (rec_setfilter_or, rec_range_variant_fieldrefvalue)
    // and ExtraFieldRefShapes (fr_setfilter_ne_variant): the Integers 5 and 12.
    Row {
        kinds: &[Number::Integer],
        shape: Shape::Calls(&[
            REC_SETRANGE_VV,
            REC_SETRANGE_V_FRV,
            REC_SETRANGE_FRV,
            REC_SETFILTER_PCT1_V,
            REC_SETFILTER_NE_V,
            REC_SETFILTER_RANGE_VV,
            REC_SETFILTER_OR_VV,
            FR_SETRANGE_FRV,
            FR_SETFILTER_NE_X,
            FR_SETFILTER_NE_V,
            FR_SETFILTER_OR_XX,
        ]),
        state: STORED_GROUP_0,
    },
    // ExtraFieldRefShapes fr_setfilter_ne_negative: -7.
    Row {
        kinds: &[Number::NegativeInteger],
        shape: Shape::Calls(&[FR_SETFILTER_NE_X]),
        state: STORED_GROUP_0,
    },
    // ExtraRecordShapes1 rec_fieldref_decimal: 1.25 from a Decimal field.
    Row {
        kinds: &[Number::Decimal],
        shape: Shape::Calls(&[REC_SETRANGE_FRV]),
        state: STORED_GROUP_0,
    },
    // TemporaryRecord temp_setrange_int, temp_setfilter_pct1, temp_fr_setrange_int (a RecordRef through GetTable) and
    // OpenTemporaryRecordRef open_temp_fr_setrange_int (a RecordRef opened with Open(Table, true)): 5, on rows of their own.
    Row {
        kinds: &[Number::Integer],
        shape: Shape::Calls(&[REC_SETRANGE_V, REC_SETFILTER_PCT1_V, FR_SETRANGE_X]),
        state: TEMPORARY_GROUP_0,
    },
    // TemporaryRecord temp_negative: -7.
    Row {
        kinds: &[Number::NegativeInteger],
        shape: Shape::Calls(&[REC_SETRANGE_V]),
        state: TEMPORARY_GROUP_0,
    },
    // Codeunit 57412 (table 57413) FilterGroup1_Record rec_filtergroup1, FilterGroup1_FieldRef fr_filtergroup1: 5.
    Row {
        kinds: &[Number::Integer],
        shape: Shape::Calls(&[REC_SETRANGE_V, FR_SETRANGE_X]),
        state: STORED_GROUP_1,
    },
    // ExtraRecordShapes1 rec_filtergroup2: 5.
    Row {
        kinds: &[Number::Integer],
        shape: Shape::Calls(&[REC_SETRANGE_V]),
        state: STORED_GROUP_2,
    },
];

/// The measured rows of a number whose Format text is longer than the Code field.
const NUMBER_LONGER_THAN_CODE: &[Row] = &[
    // Lengths rec_cod3_longer, fr_cod3_longer; ExtraRecordShapes2 rec_setfilter_cod3_longer; ExtraFieldRefShapes
    // fr_setfilter_cod3_longer: 12345 into a Code[3] field.
    Row {
        kinds: &[Number::Integer],
        shape: Shape::Calls(&[REC_SETRANGE_V, FR_SETRANGE_X, REC_SETFILTER_PCT1_V, FR_SETFILTER_PCT1_X]),
        state: STORED_GROUP_0,
    },
    // ExtraRecordShapes2 rec_decimal_cod3_longer: 1.25 into a Code[3] field.
    Row {
        kinds: &[Number::Decimal],
        shape: Shape::Calls(&[REC_SETRANGE_V]),
        state: STORED_GROUP_0,
    },
];

/// The measured rows of a number into a Text field.
const NUMBER_INTO_TEXT: &[Row] = &[
    // Corpus PR 1552 on every route it measures.
    Row {
        kinds: PR1552_KINDS,
        shape: Shape::Pr1552,
        state: STORED_GROUP_0,
    },
    // ExtraRecordShapes2 rec_txt_setfilter_int, rec_txt_setfilter_big: 5 and 123456789 into a Text[30] field.
    Row {
        kinds: &[Number::Integer, Number::BigInteger123456789],
        shape: Shape::Calls(&[REC_SETFILTER_PCT1_V]),
        state: STORED_GROUP_0,
    },
];

/// Whether the call `at` on a record in `state` is a shape the cells of `pair` measure, on a field of type `field`.
fn measured_call(at: CellAt, field: &RtType, state: State, pair: Pair) -> bool {
    let (rows, kind) = match pair {
        Pair::Pr1552 => return state == STORED_GROUP_0 && pr1552_call(at, field),
        Pair::NumberIntoCode(kind) => (NUMBER_INTO_CODE, kind),
        Pair::NumberLongerThanCode(kind) => (NUMBER_LONGER_THAN_CODE, kind),
        Pair::NumberIntoText(kind) => (NUMBER_INTO_TEXT, kind),
        Pair::TypedBoolean => return state == STORED_GROUP_0 && typed_boolean_call(at),
        Pair::GuidText => return guid_text_row(at).is_some() && (GUID_TEXT_STATES.contains(&state)),
    };
    let called = at.written.map(|written| key(at.call, written, at.values, at.filter));
    rows.iter().any(|row| {
        row.kinds.contains(&kind)
            && row.state == state
            && match row.shape {
                Shape::Pr1552 => pr1552_call(at, field),
                Shape::Calls(calls) => called.is_some_and(|c| calls.contains(&c)),
            }
    })
}

/// A call that gives a Text or Code to a Guid field (corpus PR 2022, assumption guid-field-text-filter), the filter texts
/// it is measured with and the record states it is measured on.
struct GuidTextRow {
    call: Call,
    written: Written,
    filters: &'static [Filter],
}

/// Stored and temporary, filter group 0: every row of `GUID_TEXT_ROWS` is measured on both
/// (GuidFieldTextFilter.al `Temp_*` for `Record.SetFilter('<>%1')`, GuidFieldTextFilterMore.al `Temp_*` and `Temp*_*` for the others).
const GUID_TEXT_STATES: &[State] = &[STORED_GROUP_0, TEMPORARY_GROUP_0];

/// `Record.SetFilter(G, F, X)` and `Record.SetRange(G, X)` with X a Text, Code or Label (GuidFieldTextFilter.al,
/// GuidFieldTextFilterMore.al: a literal, a Text variable, a Label, a Code variable, a Text or Code field of a record and a
/// function result), `FieldRef.SetFilter('<>%1' | '>%1', X)` with such an X (Typed, or Label), and one `FieldRef.Value()` of a
/// Text or Code field in the same calls (GuidFieldTextFilterMore.al, codeunit "GTF FieldRef Value Tests"). The filter text
/// `%1` of `FieldRef.SetFilter` is `Call::FieldRefSetFilter`, a row of its own.
const GUID_TEXT_ROWS: &[GuidTextRow] = &[
    GuidTextRow {
        call: Call::RecordSetFilter,
        written: Written::Text,
        filters: &[Filter::Pct1, Filter::NotEqual, Filter::Greater],
    },
    GuidTextRow {
        call: Call::RecordSetFilter,
        written: Written::FieldRefValue,
        filters: &[Filter::Pct1, Filter::NotEqual, Filter::Greater],
    },
    GuidTextRow {
        call: Call::RecordSetRange,
        written: Written::Text,
        filters: &[Filter::NoText],
    },
    GuidTextRow {
        call: Call::RecordSetRange,
        written: Written::FieldRefValue,
        filters: &[Filter::NoText],
    },
    GuidTextRow {
        call: Call::FieldRefSetFilterOther,
        written: Written::Typed,
        filters: &[Filter::NotEqual, Filter::Greater],
    },
    GuidTextRow {
        call: Call::FieldRefSetFilterOther,
        written: Written::Label,
        filters: &[Filter::NotEqual, Filter::Greater],
    },
    GuidTextRow {
        call: Call::FieldRefSetFilterOther,
        written: Written::FieldRefValue,
        filters: &[Filter::NotEqual, Filter::Greater],
    },
];

/// The row of `GUID_TEXT_ROWS` the call `at` is, by equality of the call, the way its value is written, the number of values
/// (one) and the filter text; a call lowering gave no `written` id, or a value of another number or filter text, has none.
fn guid_text_row(at: CellAt) -> Option<&'static GuidTextRow> {
    let written = at.written?;
    GUID_TEXT_ROWS
        .iter()
        .find(|row| at.values == 1 && row.call == at.call && row.written == written && row.filters.contains(&at.filter))
}

/// `FieldRef.SetRange(X)` and `FieldRef.SetFilter('%1', X)` with one typed value, the routes r and f of
/// corpus:"LT FRC Probe"/TryBool. A literal takes the same id as a variable; that BC converts both alike is measured on a Code
/// field (corpus:"SBT Bool Into Text Tests"/LiteralFalse_Cod, corpus:"SBT Bool Into Text Tests"/LiteralTrue_Cod). What no pinned
/// cell measures of the written form, the field, the frame and the earlier filter runs through an assumption
/// (`Session::assume_typed_boolean`). The field, the table, the company and the language: `Session::typed_boolean_scope`.
fn typed_boolean_call(at: CellAt) -> bool {
    matches!(at.call, Call::FieldRefSetRange | Call::FieldRefSetFilter)
        && at.written == Some(Written::Typed)
        && at.values == 1
}

/// The measured calls of corpus PR 1552: the routes of the probe (a, aLit, c: typed SetRange; b: Variant SetRange; d1, d2: a
/// Variant and a typed value; e, eLit: typed SetFilter('%1', X); f: Variant SetFilter('%1', V); gr: Record.SetRange(Field, V))
/// with their number of values. Mixed only on a Date, Time or DateTime field (d1 and d2 run on those only).
fn pr1552_call(at: CellAt, field: &RtType) -> bool {
    let temporal = matches!(field, RtType::Date | RtType::Time | RtType::DateTime);
    let values = at.values;
    match (at.call, at.written) {
        (Call::FieldRefSetRange, Some(Written::Typed)) => values == 1 || values == 2,
        (Call::FieldRefSetRange, Some(Written::Variant)) => values == 1,
        (Call::FieldRefSetRange, Some(Written::Mixed)) => values == 2 && temporal,
        (Call::FieldRefSetFilter, Some(Written::Typed | Written::Variant)) => values == 1,
        (Call::RecordSetRange, Some(Written::Variant)) => values == 1,
        _ => false,
    }
}

impl Session {
    /// Converts the values of `FieldRef.<method>` on the FieldRef `lib` (`args`, written as `written`, `None` for a call lowering
    /// keeps the catalog id for) where a measured cell says so; raises its error; refuses a value of another type than the
    /// field's that no cell measures in this shape.
    pub(crate) fn fieldref_setrange_convert(
        &mut self,
        method: &str,
        lib: &Rc<RefCell<LibraryValue>>,
        args: &mut [Value],
        written: Option<Written>,
    ) -> Result<(), Signal> {
        // The probe reads a FieldRef of `RecordRef.Field`; one of `KeyRef.FieldIndex` is not measured.
        let (rec, pos, written) = match &*lib.borrow() {
            LibraryValue::FieldRef(r, p) => (r.clone(), *p, written),
            LibraryValue::KeyFieldRef(r, p) => (r.clone(), *p, None),
            _ => return Ok(()),
        };
        let (call, text, values) = match method {
            "SetRange" => (Call::FieldRefSetRange, None, &mut args[..]),
            "SetFilter" => match args.split_first_mut() {
                Some((text, values)) if !values.is_empty() => {
                    let pct1 = values.len() == 1 && filter_text(Some(text)).as_str() == "%1";
                    let call = if pct1 {
                        Call::FieldRefSetFilter
                    } else {
                        Call::FieldRefSetFilterOther
                    };
                    (call, Some(&*text), values)
                }
                _ => return Ok(()),
            },
            _ => return Ok(()),
        };
        self.setrange_convert(&rec, pos, values, written, call, text)
    }

    /// The same for `Record.SetRange(Field, ...)` and `Record.SetFilter(Field, Text, ...)` (`args`: the field position and the
    /// rest); `written` is `Some(Variant)` for `Record.SetRange` with one or two values and `Record.SetFilter`, each value
    /// written as a Variant, `Some(FieldRefValue)` for `Record.SetRange(Field, FR.Value())` and `Record.SetFilter(Field, Text,
    /// FR.Value())`, `Some(Text)` for one Text, Code or Label value, `None` for every other shape (lowering keeps the catalog
    /// id).
    pub(crate) fn record_setrange_convert(
        &mut self,
        call: Call,
        rec: &Rc<RefCell<RecordState>>,
        args: &mut [Value],
        written: Option<Written>,
    ) -> Result<(), Signal> {
        let Some((Value::Integer(p), rest)) = args.split_first_mut() else {
            return Ok(());
        };
        let Ok(pos) = usize::try_from(*p) else { return Ok(()) };
        let (values, text) = match call {
            Call::RecordSetFilter => match rest.split_first_mut() {
                Some((text, values)) => (values, Some(&*text)),
                None => return Ok(()),
            },
            _ => (rest, None),
        };
        self.setrange_convert(rec, pos, values, written, call, text)
    }

    fn setrange_convert(
        &mut self,
        rec: &Rc<RefCell<RecordState>>,
        pos: usize,
        values: &mut [Value],
        written: Option<Written>,
        call: Call,
        text: Option<&Value>,
    ) -> Result<(), Signal> {
        if values.is_empty() {
            return Ok(());
        }
        let t = self.table(rec)?;
        let Some(f) = t.fields.get(pos) else { return Ok(()) };
        // The filter text of a SetFilter call (`text`) is read only where a number-into-Code or -Text row may apply.
        let number_rows =
            matches!(f.ty, RtType::Code(_) | RtType::Text(_)) && values.iter().any(|v| number_kind(v).is_some());
        // ... and for a Text or Code into a Guid field (`GUID_TEXT_ROWS`).
        let guid_rows = f.ty == RtType::Guid && values.iter().any(|v| matches!(v, Value::Text(_) | Value::Code(_)));
        let filter = match text {
            None => Filter::NoText,
            Some(text) if number_rows || guid_rows => Filter::of(Some(text)),
            Some(_) => Filter::NotRead,
        };
        let state = || {
            let r = rec.borrow();
            State {
                temporary: r.temporary,
                filter_group: r.filter_group,
            }
        };
        let at = CellAt {
            call,
            written,
            values: values.len(),
            filter,
        };
        // The probes' facts: an en-US session, a stored field of the table's own (no FlowField, FlowFilter or system field),
        // and the call and record state `measured_call` names for the pair.
        // Read only for a cell that runs in the measured shape alone (most values have no cell).
        let measured = |pair: Pair| {
            self.global_language() == 1033
                && f.stored
                && f.id < 2_000_000_000
                && measured_call(at, &f.ty, state(), pair)
        };
        let other_type = |v: &Value| !al_builtins::fieldref_convert::own_type(v, &f.ty);
        let named = text
            .filter(|_| values.iter().any(other_type))
            .and_then(|text| named_values(filter_text(Some(text)).as_str(), values.len()));
        // BC ends a range on a Date in a DateTime field at the end of that day (the probe's FilterTexts_Date_IntoDateTime); the
        // runner has no such value, so the call goes on as before the table.
        let day_end =
            f.ty == RtType::DateTime && text.is_some_and(|text| filter_text(Some(text)).as_str().contains("..%"));
        let measured_text = text.is_none() || named.is_some();
        let order = match named {
            Some(named) if self.filter_table_applies(rec, at, f.id) => {
                let skipped = |(i, v): &(usize, &Value)| !named.contains(i) && other_type(v);
                if values
                    .iter()
                    .enumerate()
                    .filter(skipped)
                    .any(|(_, v)| !matches!(self.setrange_cell(v, &f.ty, at), None | Some(Cell::MainEveryShape)))
                {
                    // Without this order the value went through its cell, which marks, raises or refuses.
                    assume(Assumption::FieldRefOtherTypeValue);
                }
                Some(named)
            }
            _ => None,
        };
        for k in 0..order.as_ref().map_or(values.len(), Vec::len) {
            let i = order.as_ref().map_or(k, |order| order[k]);
            let v = &mut values[i];
            let table = measured_text && !(day_end && matches!(v, Value::Date(..)));
            // A Boolean in any other shape goes on below, as before.
            if let Some(converted) = self.typed_boolean_cell(v, &t, pos)
                && measured(Pair::TypedBoolean)
                && self.typed_boolean_scope(rec, &t, pos)
            {
                // Lowering marks the forms the cells write (`FieldRef.SetRangeBoolean#1`); `fieldref_op` takes the mark later.
                let pinned_form = self.written_arg == Some(WrittenArg::FieldRefBoolean);
                self.assume_typed_boolean(rec, &t, pos, converted.is_err(), pinned_form);
                *v = converted?;
                continue;
            }
            let kind = number_kind(v);
            let (pair, too_long) = match (&f.ty, kind) {
                (RtType::Code(_), Some(k)) => (Pair::NumberIntoCode(k), Some(Pair::NumberLongerThanCode(k))),
                (RtType::Text(_), Some(k)) => (Pair::NumberIntoText(k), None),
                (RtType::Guid, _) if matches!(v, Value::Text(_) | Value::Code(_)) && guid_text_row(at).is_some() => {
                    (Pair::GuidText, None)
                }
                _ => (Pair::Pr1552, None),
            };
            let cell = self.setrange_cell(v, &f.ty, at);
            // A cell of corpus PR 1552 goes first: it runs through its own entry. No cell measures a system field (SystemRowVersion).
            if i == 0
                && f.id < 2_000_000_000
                && matches!(cell, Some(Cell::Convert(_) | Cell::Unmeasured))
                && !(matches!(cell, Some(Cell::Convert(_))) && measured(pair))
                && let Some(e) = self.text_with_letter_error(v, &f.ty, &rec.borrow(), at, text)
            {
                return Err(e);
            }
            match cell {
                Some(Cell::MainEveryShape) => {}
                // A number into a number field that fits it: the filter converts it, as before the table.
                None if number_fits(v, &f.ty) => {}
                None => {
                    if let Some(converted) = self.other_type_filter(rec, &t, pos, v, at, table) {
                        *v = converted?;
                    }
                }
                // Main's answer, measured by the open probe alone.
                Some(Cell::Main(entry)) if measured(pair) => assume(entry),
                Some(Cell::MainPinned) if measured(pair) => {}
                Some(Cell::Convert(converted)) if measured(pair) => {
                    assume(Assumption::SetRangeOtherTypeConvert);
                    *v = converted?;
                }
                Some(Cell::Raise(entry, e)) if measured(pair) => {
                    assume(entry);
                    return Err(e);
                }
                Some(Cell::TooLong(e)) if too_long.is_some_and(measured) => {
                    assume(Assumption::SetRangeOtherTypeConvert);
                    return Err(e);
                }
                Some(
                    cell @ (Cell::Main(_)
                    | Cell::MainPinned
                    | Cell::Convert(_)
                    | Cell::Raise(..)
                    | Cell::TooLong(_)
                    | Cell::Unmeasured
                    | Cell::Refused(_)),
                ) => {
                    if let Some(converted) = self.other_type_filter(rec, &t, pos, v, at, table) {
                        *v = converted?;
                        continue;
                    }
                    let entry = match cell {
                        Cell::Refused(entry) | Cell::Main(entry) | Cell::Raise(entry, _) => entry,
                        _ => ENTRY,
                    };
                    return Err(Signal::unsupported(format!(
                        "SetRange or SetFilter of {} into a {} field in a shape no cell measures (assumption {})",
                        v.describe(),
                        f.ty.describe(),
                        entry.info().id
                    )));
                }
            }
        }
        Ok(())
    }

    /// Whether the table of [`Session::other_type_filter`] is measured for the call on the field `id`: under GlobalLanguage 1033
    /// (the errors follow the language), on no system field, in a Record call with Variants alone, and not in `Record.SetFilter` in
    /// filter group 6, the one of the FlowFilters of a SubPageView.
    fn filter_table_applies(&self, rec: &Rc<RefCell<RecordState>>, at: CellAt, id: u32) -> bool {
        self.global_language() == 1033
            && id < 2_000_000_000
            && (at.written == Some(Written::Variant)
                || !matches!(at.call, Call::RecordSetRange | Call::RecordSetFilter))
            && !(at.call == Call::RecordSetFilter && rec.borrow().filter_group == 6)
    }

    /// The conversion of `v`, a value of the call `at`, by the table every FieldRef call shares
    /// ([`Session::other_type_value`]), in the calls its probe measures: a `FieldRef` call or a Record call
    /// with Variants, without a filter text or with one [`named_values`] reads (`table`), any number of values. `None`: the call is not measured, and the caller goes on as before.
    fn other_type_filter(
        &self,
        rec: &Rc<RefCell<RecordState>>,
        t: &al_data::TableDef,
        pos: usize,
        v: &Value,
        at: CellAt,
        table: bool,
    ) -> Option<Result<Value, Signal>> {
        let ty = &t.fields[pos].ty;
        if !table
            || al_builtins::fieldref_convert::own_type(v, ty)
            || !self.filter_table_applies(rec, at, t.fields[pos].id)
        {
            return None;
        }
        let variant = match (at.call, at.written) {
            (_, Some(Written::Variant)) => Some(true),
            (_, Some(Written::Typed | Written::FieldRefValue | Written::Label)) => Some(false),
            _ => None,
        };
        // The filter text the runner writes for a DateTime of the year 1 is not BC's (`temporal_cell`, Time_DT).
        // Midnight into a Date field is no error in BC, and no test of the table has it.
        if matches!(
            (v, ty),
            (Value::Time(1..), RtType::DateTime) | (Value::Time(1), RtType::Date)
        ) {
            return None;
        }
        // The probe has no DateFormula and no RecordId.
        if matches!(v, Value::DateFormula(_) | Value::Library(..)) {
            return None;
        }
        // A text that names a member is an ordinal or raises (the probe's `TxtMember_`; no pin has it), but no cell has a member
        // that is a number.
        let mut member = false;
        if let (RtType::Option(_) | RtType::Enum(_), Value::Text(s) | Value::Code(s)) = (ty, v) {
            let named = self.text_names_member(t, pos, s.as_str()).ok()?;
            if s.as_str().bytes().any(|b| b.is_ascii_digit()) && named? {
                return None;
            }
            member = named.unwrap_or(true);
        }
        // The calls of corpus:"LT FRC Probe"/TryDate and its siblings: one typed value to `SetRange` or `SetFilter('%1')`.
        let state = {
            let r = rec.borrow();
            (r.temporary, r.filter_group)
        };
        let pinned_call = matches!(at.call, Call::FieldRefSetRange | Call::FieldRefSetFilter)
            && at.written == Some(Written::Typed)
            && at.values == 1
            && state == (false, 0)
            && self.pinned_field(t, pos)
            && !member
            && pinned_pair(v, ty)
            && al_builtins::fieldref_convert::pinned(v, ty);
        // Before the table a pair with a cell of its own was refused here, and SetFilter refused where the conversion raised.
        let set_range = matches!(at.call, Call::FieldRefSetRange | Call::RecordSetRange);
        let before = || match v {
            _ if self.setrange_cell(v, ty, at).is_some() => None,
            Value::Text(s) | Value::Code(s) if !set_range => number_in_filter_text(s.as_str(), ty).map(Ok),
            _ => Some(al_builtins::ops::convert(v.clone(), ty)).filter(|r| r.is_ok() || set_range),
        };
        self.other_type_value(t, pos, v, variant, pinned_call, before)
    }

    /// The measured cell of the value `v` into a field of type `ty`, given to the call `at`; `None` for a pair of types the probe
    /// does not measure (a value of the field's own type among them): main's conversion stays.
    fn setrange_cell(&self, v: &Value, ty: &RtType, at: CellAt) -> Option<Cell> {
        let from28 = self.has(al_version::Gate::FieldRefTextNumberEvaluateErrorFrom28);
        let text = match v {
            Value::Text(s) | Value::Code(s) => Some(s.as_str()),
            _ => None,
        };
        match ty {
            // SrcFilterConvertKinds.al:452-686 (Int5_Cod .. DecNeg125_Txt): the Format text, `1,000.5` and `-1.25` too; a Boolean
            // has its own evidence (`bool_into_text`).
            RtType::Code(_) | RtType::Text(_) => match v {
                Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_) => Some(number_into_text(v, ty, self)),
                Value::Boolean(b) => Some(bool_into_text(*b, ty)),
                _ => None,
            },
            // SrcFilterConvertKinds.al:729-1381 (CodeABC_Int .. TxtEmpty_Dec, Code1000_Int, Code1000_Big); digits (Code123_Int,
            // Code123_Dec) and, into a Decimal, `1.5` and `1,000` (Txt15_Dec, Code1000_Dec) are main's answer. Digits into an
            // Integer or BigInteger field run through the assumption text-digits-to-integer (al-builtins `ops.rs`) in every
            // shape; into a Decimal field no other entry covers them, so they run in the measured shape only. The Text `1.5` in a
            // Variant given to FieldRef.SetRange alone is pinned: corpus:"LT FRM Numeric Tests"/Filter_Dec_Range, corpus:"LT FRM Numeric Tests"/Filter_Dec_Range#'rtext.Dec' (Filter_Dec_Range `rtext.Dec`);
            // a Code or another Decimal text there runs through the entry.
            RtType::Integer | RtType::BigInteger | RtType::Decimal => {
                let s = text?;
                let decimal = matches!(ty, RtType::Decimal);
                let whole = matches!(ty, RtType::Integer | RtType::BigInteger);
                Some(if no_number_text(s, ty) {
                    Cell::Convert(Err(text_evaluate_error(s, ty, from28)?))
                } else if whole && digits(s) {
                    Cell::MainEveryShape
                } else if decimal && matches!(v, Value::Text(t) if t.as_str() == "1.5") && variant_setrange(at) {
                    Cell::MainPinned
                } else if decimal && (digits(s) || decimal_point(s) || one_group(s)) {
                    Cell::Main(ENTRY)
                } else {
                    Cell::Unmeasured
                })
            }
            // SrcFilterConvertKinds.al:1406-1598 (Code123_Bool .. Int0_Bool).
            RtType::Boolean => match (v, text) {
                (_, Some(s)) if digits(s) => Some(Cell::Convert(Ok(Value::Boolean(s.bytes().any(|b| b != b'0'))))),
                (_, Some(s)) if letters(s) => Some(Cell::Convert(Err(text_evaluate_error(s, ty, from28)?))),
                (Value::Integer(n @ (0 | 1)), _) => Some(Cell::Convert(Ok(Value::Boolean(*n == 1)))),
                (Value::Integer(_), _) | (_, Some(_)) => Some(Cell::Unmeasured),
                _ => None,
            },
            RtType::Guid => text.map(|s| guid_cell(s, at, from28)),
            RtType::Date | RtType::Time | RtType::DateTime => self.temporal_cell(v, ty, from28),
            _ => None,
        }
    }

    /// Into a Date, Time or DateTime field (SrcSetRangeConvert.al:920-5680; SrcFilterConvertKinds.al:1616-1714 CodeABC_D,
    /// TxtXY_D).
    fn temporal_cell(&self, v: &Value, ty: &RtType, from28: bool) -> Option<Cell> {
        let formatted = || al_builtins::format::try_format(v, 0, 0, self).ok();
        let variant_cell = || match al_builtins::fieldref_convert::into_field(v, ty, true, from28, self) {
            Some(r) => Cell::Convert(r),
            None => Cell::Unmeasured,
        };
        // The text BC 28 evaluates (an Integer and a BigInteger as digits without grouping); BC 27 names the .NET type
        // (`nav_of`).
        let text = match v {
            Value::Integer(n) if *n >= 0 => Some(n.to_string()),
            Value::BigInteger(n) if *n >= 0 => Some(n.to_string()),
            Value::Decimal(d) if *d >= Decimal::ZERO && *d < Decimal::from(1000) && d.scale() <= 2 => formatted(),
            Value::Boolean(true) | Value::Guid(_) => formatted(),
            Value::Text(s) | Value::Code(s) => Some(s.as_str().to_string()),
            Value::Duration(ms) if (1..60_000).contains(ms) => formatted(),
            // Opt_* and Enum_* measure the member `One`: a member whose Format text is its name of letters (`letters`).
            Value::Option(..) | Value::Enum(..) => match member_text(formatted(), self.member_name(v)) {
                Some(text) => Some(text),
                None => return Some(Cell::Unmeasured),
            },
            // A negative number, false, a Decimal out of the measured size, a longer Duration.
            Value::Integer(_)
            | Value::BigInteger(_)
            | Value::Decimal(_)
            | Value::Boolean(false)
            | Value::Duration(_) => {
                return Some(Cell::Unmeasured);
            }
            // Date_DT, DateZero_DT: that day at midnight, main's answer.
            Value::Date(..) if matches!(ty, RtType::DateTime) => return Some(Cell::Main(ENTRY)),
            // SrcSetRangeConvert.al Date_T, Time_D, DT_D, DT_T and the undefined values (DateZero_T, TimeZero_D, TimeZero_DT,
            // DTZero_D, DTZero_T): the same on every major.
            Value::Date(0, false) if matches!(ty, RtType::Time) => return Some(Cell::Convert(Ok(Value::Time(0)))),
            Value::Time(0) if matches!(ty, RtType::Date) => return Some(Cell::Convert(Ok(Value::Date(0, false)))),
            Value::Time(0) if matches!(ty, RtType::DateTime) => return Some(Cell::Convert(Ok(Value::DateTime(0)))),
            Value::DateTime(0) if matches!(ty, RtType::Date) => return Some(Cell::Convert(Ok(Value::Date(0, false)))),
            Value::DateTime(0) if matches!(ty, RtType::Time) => return Some(Cell::Convert(Ok(Value::Time(0)))),
            Value::Date(_, false) if matches!(ty, RtType::Time) => return Some(variant_cell()),
            Value::Time(_) if matches!(ty, RtType::Date) => return Some(variant_cell()),
            // Time_DT (SrcSetRangeConvert.al) measures that time on 0001-01-02 and reads it back as `01/02/0001 10:00 AM`; the
            // filter text al-runner writes for a DateTime of year 1 is `01/02/1`, so this cell stays refused.
            Value::Time(_) if matches!(ty, RtType::DateTime) => return Some(Cell::Unmeasured),
            Value::DateTime(_) if matches!(ty, RtType::Date | RtType::Time) => return Some(variant_cell()),
            // A closing date (`Date(_, true)`) into a Time field.
            Value::Date(..) if matches!(ty, RtType::Time) => return Some(Cell::Unmeasured),
            _ => return None,
        };
        Some(match (nav_of(v), text) {
            (Some(nav), Some(text)) => Cell::Convert(Err(temporal_value_error(nav, &text, ty, from28))),
            _ => Cell::Unmeasured,
        })
    }

    /// The name of the member an Option or Enum value holds.
    fn member_name(&self, v: &Value) -> Option<String> {
        match v {
            Value::Option(o, names) => usize::try_from(*o).ok().and_then(|i| names.get(i)).cloned(),
            Value::Enum(id, o) => self.engine.program.objects.get(*id as usize).and_then(|obj| {
                obj.enum_values
                    .iter()
                    .find(|(n, _)| n == o)
                    .map(|(_, name)| name.clone())
            }),
            _ => None,
        }
    }
}

/// Whether corpus:"LT FRC Bool Date Tests", corpus:"LT FRC Number Tests", corpus:"LT FRC Text Tests" and corpus:"LT FRC More Tests"
/// have a value of the kind of `v` in a field of type `ty`.
fn pinned_pair(v: &Value, ty: &RtType) -> bool {
    let number = matches!(
        v,
        Value::Boolean(_) | Value::Date(..) | Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_)
    );
    let text = matches!(v, Value::Text(_) | Value::Code(_));
    match ty {
        RtType::Integer | RtType::BigInteger | RtType::Decimal | RtType::Boolean | RtType::Guid => number,
        RtType::Date | RtType::Option(_) => number || text,
        _ => false,
    }
}

/// What a text that `SetFilter` writes into the filter text as it is means there for a field of type `ty`: a number is the
/// ordinal of a member, and `0` a Duration of nothing.
fn number_in_filter_text(s: &str, ty: &RtType) -> Option<Value> {
    let n = s.trim().parse::<i32>().ok()?;
    match ty {
        RtType::Option(m) if n >= 0 && s.trim() == s => Some(Value::Option(n, m.clone())),
        RtType::Enum(id) => Some(Value::Enum(*id, n)),
        RtType::Duration if n == 0 => Some(Value::Duration(0)),
        _ => None,
    }
}

/// Whether the value `v` is a number that a field of the number type `ty` holds unchanged.
fn number_fits(v: &Value, ty: &RtType) -> bool {
    let number = matches!(
        v,
        Value::Integer(_) | Value::BigInteger(_) | Value::Decimal(_) | Value::Option(..) | Value::Enum(..)
    );
    let field = matches!(ty, RtType::Integer | RtType::BigInteger | RtType::Decimal);
    number && field && al_builtins::ops::convert(v.clone(), ty).is_ok()
}

/// The call a value is given to, how its values are written and how many there are.
#[derive(Clone, Copy)]
struct CellAt {
    call: Call,
    written: Option<Written>,
    values: usize,
    filter: Filter,
}

/// `FieldRef.SetRange(V)`: one value, written as a Variant.
fn variant_setrange(at: CellAt) -> bool {
    at.call == Call::FieldRefSetRange && at.written == Some(Written::Variant) && at.values == 1
}

/// A Text or Code `s` into a Guid field. SrcFilterConvertKinds.al:1730-1849 (CodeABC_G, Code123_G, TxtXY_G, TxtGuid_G): routes b,
/// f and gr raise the Evaluate error; the typed SetRange routes (a, c) raise the Guid format error or give the Guid a valid text
/// gives (main's answer); the typed SetFilter('%1', X) route (e) gives the Guid of a valid text (main's answer) and raises the
/// Guid format error itself for `ABC`, `123` and `XY`, without the filter error around it; 32 hexadecimal digits without
/// hyphens (main's Guid for an assignment) are not measured there. `Record.SetRange` of one Text that
/// holds a Guid filters on that Guid (main's answer) in every shape: a text literal in
/// corpus:"XP TSDC Tests"/TSDC_DeleteAllOtherApp, a Label in
/// corpus:"LT Y35 Tenant Profile Setting"/C303_TenantProfileSetting_RowsAndWrites.
fn guid_cell(s: &str, at: CellAt, from28: bool) -> Cell {
    let guid = || hyphened_guid(s);
    let hex32 = || hex32_guid(s);
    match (at.call, at.written) {
        (_, Some(Written::Variant)) if !s.is_empty() => Cell::Convert(Err(guid_value_error("NavVariant", s, from28))),
        (Call::FieldRefSetRange, Some(Written::Typed)) if !s.is_empty() => Cell::Main(ENTRY),
        (Call::FieldRefSetFilter, Some(Written::Typed)) if guid() => Cell::Main(ENTRY),
        (Call::FieldRefSetFilter, Some(Written::Typed)) if hex32() => Cell::Unmeasured,
        (Call::FieldRefSetFilter, Some(Written::Typed)) if letters(s) || digits(s) => {
            Cell::Convert(al_builtins::native::invalid_guid_format())
        }
        // One value written in any way but a Variant: a `FieldRef.Value()` (its own written id since corpus PR 1677) keeps it.
        (Call::RecordSetRange, None | Some(Written::FieldRefValue | Written::Text)) if at.values == 1 && guid() => {
            Cell::MainEveryShape
        }
        // GuidFieldTextFilter.al and GuidFieldTextFilterMore.al (corpus PR 2022), `GUID_TEXT_ROWS`.
        _ if guid_text_row(at).is_some() => guid_text_cell(s),
        _ => Cell::Unmeasured,
    }
}

/// Whether `s` is a Guid text of 8-4-4-4-12 hexadecimal digits, with or without braces.
fn hyphened_guid(s: &str) -> bool {
    al_builtins::ops::parse_guid(s).is_some()
}

/// Whether `s` is 32 hexadecimal digits without hyphens.
fn hex32_guid(s: &str) -> bool {
    al_builtins::ops::parse_guid_without_hyphens(s).is_some()
}

/// A Text or Code `s` into a Guid field in a call `GUID_TEXT_ROWS` names. GuidFieldTextFilter.al (corpus PR 2022, assumption
/// guid-field-text-filter): the eleven values of GuidFieldTextFilter.al in its four sources, and the Guid in braces, 32
/// hexadecimal digits in upper and in lower case, the empty text and `XY` of GuidFieldTextFilterMore.al in the further sources
/// and states. 8-4-4-4-12 hexadecimal digits with or without braces, in either case, and 32 hexadecimal digits without hyphens
/// in either case filter on that Guid (main's answer); the empty text, `XY`, `ABC` and `123` raise the Guid format error on
/// every one of these calls. Any other text is not measured.
fn guid_text_cell(s: &str) -> Cell {
    let entry = Assumption::GuidFieldTextFilter;
    if (hyphened_guid(s) || hex32_guid(s)) && s == s.trim() {
        Cell::Main(entry)
    } else if matches!(s, "" | "XY" | "ABC" | "123") {
        Cell::Raise(entry, al_builtins::native::invalid_guid_format::<()>().unwrap_err())
    } else {
        Cell::Unmeasured
    }
}

/// An Integer, BigInteger or Decimal into a Code or Text field: its Format text, of the sizes `number_kind` names; which kind
/// runs in which shape and record state is `NUMBER_INTO_CODE` and `NUMBER_INTO_TEXT`. A Format text longer than a Code field
/// raises the string-length error with that text (`NUMBER_LONGER_THAN_CODE`) from the one owner of that error,
/// `ops::number_into_text_field`, which raises it for a text of any length longer than its Code field
/// (corpus:"PA Scalar Contracts"/CodeAssign_UpperAndTrim `too_long_11`, corpus:"LT Y49 FieldRef Text"/FrEnum_IntoText250Param, corpus:"LT Y49 FieldRef Text"/FrEnum_IntoTextVariable); longer than a
/// Text field is not measured: refused.
fn number_into_text(v: &Value, ty: &RtType, ctx: &Session) -> Cell {
    let code = matches!(ty, RtType::Code(_));
    if number_kind(v).is_none() {
        return Cell::Unmeasured;
    }
    match al_builtins::ops::number_into_text_field(v, ty, ctx) {
        Some(Ok(text)) => Cell::Convert(Ok(text)),
        // The one error of a number's Format text into a Code field is the length error of `fit`.
        Some(Err(e @ Signal::Error(_))) if code => Cell::TooLong(e),
        Some(Err(Signal::Error(_))) => Cell::Unmeasured,
        Some(Err(e)) => Cell::Convert(Err(e)),
        None => Cell::Unmeasured,
    }
}

/// A Boolean `b` into a Code or Text field `ty`, through the entry setrange-bool-into-text, on every route of `measured_call`
/// (the same on the Business Central majors 27, 28 and 29): the Format text when it fits the field, `NO` / `YES` in a Code field
/// and `No` / `Yes` in a Text field (the earlier conversion); a field shorter than the Format text raises the string-length error
/// with the Format text, not upper case in a Code field. Corpus PR 1575, SrcFilterBoolIntoText.al:262-629 (BoolFalse_Cod ..
/// BoolTrue_Txt2048: false into Code[1, 2, 3, 10, 20, 50, 250] and Text[1, 2, 3, 50, 100, 2048], true into Code[1, 2, 3, 10, 50,
/// 250] and Text[1, 2, 3, 100, 2048]), and corpus PR 1552 (SrcFilterConvertKinds.al BoolTrue_Cod, BoolTrue_Txt: true into
/// Code[20] and Text[50]). The cells measure both sides of the boundary for each value and kind (length 1 and 2 against 3 for
/// `Yes`, length 1 against 2 for `No`) and lengths up to 250 (Code) and 2048 (Text), so the rule serves every field length.
fn bool_into_text(b: bool, ty: &RtType) -> Cell {
    let entry = Assumption::SetRangeBoolIntoText;
    let (RtType::Code(Some(len)) | RtType::Text(Some(len))) = ty else {
        return Cell::Refused(entry);
    };
    let format = if b { "Yes" } else { "No" };
    if format.len() <= *len as usize {
        return Cell::Main(entry);
    }
    // `string_length_error` raises for every length it is given.
    Cell::Raise(
        entry,
        al_builtins::ops::string_length_error::<()>(format, *len).unwrap_err(),
    )
}

/// A text the probe measures as no number of the field's type: letters, empty, and, into an Integer or BigInteger field, digits
/// with one decimal point (`1.5`) or one thousands group (`1,000`).
fn no_number_text(s: &str, ty: &RtType) -> bool {
    let whole = matches!(ty, RtType::Integer | RtType::BigInteger);
    s.is_empty() || letters(s) || (whole && (decimal_point(s) || one_group(s)))
}

/// The Format text of an Option or Enum member where it is the member's name and that name is letters (`letters`).
fn member_text(text: Option<String>, name: Option<String>) -> Option<String> {
    match (text, name) {
        (Some(text), Some(name)) if name == text && letters(&name) => Some(text),
        _ => None,
    }
}

/// Two or more ASCII letters and nothing else (`ABC`, `XY`, `Yes`).
fn letters(s: &str) -> bool {
    s.len() >= 2 && s.bytes().all(|b| b.is_ascii_alphabetic())
}

/// One to nine ASCII digits (`123`, `0`).
fn digits(s: &str) -> bool {
    (1..=9).contains(&s.len()) && s.bytes().all(|b| b.is_ascii_digit())
}

/// Digits, one `.`, digits (`1.5`).
fn decimal_point(s: &str) -> bool {
    s.split_once('.').is_some_and(|(a, b)| digits(a) && digits(b))
}

/// One to three digits, `,`, three digits (`1,000`).
fn one_group(s: &str) -> bool {
    s.split_once(',')
        .is_some_and(|(a, b)| (1..=3).contains(&a.len()) && digits(a) && b.len() == 3 && digits(b))
}
