//! FlowFields (`CalcFormula`), FlowFilters, `CalcFields`, `CalcSums` and
//! `SetAutoCalcFields`.
//!
//! Every behaviour here is pinned by a corpus test (cited at the code) or is
//! refused with `Signal::Unsupported`; the open questions are listed in
//! docs/probes-needed.md. Aggregates are computed over the store's scan API
//! (ADR-003): a FlowField reads the persistent table, one row at a time.
//!
//! A FlowField's value: `calc_value` (recursion guard by table and field, `CalcStack`), the rows from
//! the store (`tally_stored`) or through the condition FlowFields of source rows
//! (`tally_source_rows`), then one `aggregate` and `finish_value` (the pinned value exceptions).

use crate::platform::value_read::database_row_value_read;
use crate::{Engine, Session};
use al_builtins::describe::Describe;
use al_builtins::filter::{
    FieldFilter, FilterExpr, OtherSourceAtSign, OtherSourceAtSignMethod, calc_formula_at_sign_other_source,
    parse_filter_both_at_signs_measured,
};
use al_builtins::native::{AlError, ErrorOrigin, NOT_CLASSIFIED, Signal, text_of, unsupported};
use al_builtins::ops;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, RtType, Value};
use al_data::{Scan, Store, TableDef, position};
use al_ir as ir;
use rust_decimal::Decimal;
use rust_decimal::prelude::ToPrimitive;
use std::cell::RefCell;
use std::cmp::Ordering;
use std::rc::Rc;

type Rec = Rc<RefCell<RecordState>>;

/// A FlowField being calculated: its table and field, whether its record is temporary, and who asked for it.
#[derive(Debug, Clone, Copy)]
pub(crate) struct CalcFrame {
    pub(crate) table: usize,
    pub(crate) field: usize,
    pub(crate) temporary: bool,
    pub(crate) asked: Asked,
}

/// Who asked for the value of a FlowField.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Asked {
    /// The AL call `Record.CalcFields` of one field on a Record variable, by codeunit code (`Session::flow_op`). Other callers of `Session::calc_fields` (SetAutoCalcFields, pages,
    /// reports, xmlports, table relations) pass `Other`.
    CalcFields,
    /// A source row's condition on a FlowField of its own table.
    SourceRow,
    /// A filter on the FlowField that a row is checked against (`Session::passes_flow_field_filters`: the scan of a read,
    /// `CalcSums`, a table relation).
    RecordFilter,
    /// A measured route on a temporary record, which reads without permission (permission_temporary_flowfield.rs).
    TemporaryHolder,
    /// As [`Asked::TemporaryHolder`], by the AL call `Record.CalcFields` itself.
    TemporaryCall,
    /// Any other caller: a query, a page, a field(..) condition, a FlowField key.
    Other,
}

/// The FlowFields being calculated, outermost first: the recursion guard of `Session::calc_value_in`.
type CalcStack = Vec<CalcFrame>;

/// What the rows of a formula came to before the value is fitted to the FlowField: how many, the sum of the field, and the
/// value a min, max or lookup chose.
#[derive(Debug, Default)]
struct Tally {
    n: i64,
    sum: Decimal,
    best: Option<Value>,
}

impl Tally {
    /// Counts `row` in, for the method of `calc`.
    fn add(&mut self, engine: &Engine, calc: &ir::CalcFormula, row: &[Value]) -> Result<(), Signal> {
        use ir::CalcMethod as M;
        self.n += 1;
        if let Some(at) = calc.field {
            database_row_value_read(engine, calc.table, row, at);
            al_builtins::placeholder_output::size_read(&row[at], "a FlowField over a record field holding the value")?;
        }
        match calc.method {
            M::Count | M::Exist => {}
            M::Sum | M::Average => {
                let v = &row[calc.field.expect("field")];
                self.sum += number(v).ok_or_else(|| non_number(v))?;
            }
            M::Lookup => {
                if self.best.is_none() {
                    self.best = Some(row[calc.field.expect("field")].clone());
                }
            }
            M::Min | M::Max => {
                let v = &row[calc.field.expect("field")];
                if let Value::Text(t) | Value::Code(t) = v
                    && al_builtins::collation::holds_ae(t)
                {
                    return unsupported(
                        "a min or max FlowField over a text with the letter `Æ` or `æ`: its order is not measured (al-runner issue 8195)",
                    );
                }
                self.best = match self.best.take() {
                    None => Some(v.clone()),
                    Some(b) => match (calc.method, ops::compare(v, &b)?) {
                        (M::Min, Ordering::Less) | (M::Max, Ordering::Greater) => Some(v.clone()),
                        (_, _) => Some(b),
                    },
                };
            }
        }
        Ok(())
    }
}

/// A value exception of a lookup, min or max (an Enum member kept, a longer Text kept) over rows a condition on a FlowField of the
/// source table chose: not pinned (al-runner issue 7623).
fn refuse_combined<T>() -> Result<T, Signal> {
    unsupported(
        "a FlowField value kept as the source holds it (Enum member, longer Text) over rows chosen by a condition on a FlowField of \
         the source table (not pinned)",
    )
}

/// Whether the rows of `t` that pass `filters`, read in primary key order, are in the order of
/// `field`: the first row has the smallest value and the last the largest. That holds when
/// `field` is a number or date in the primary key and every key field before it is pinned by
/// one equality filter. Then min and max need one row, not the whole range.
fn key_ordered_by(t: &TableDef, filters: &[FieldFilter], field: usize) -> bool {
    let orderable = matches!(
        t.fields[field].ty,
        RtType::Integer | RtType::BigInteger | RtType::Decimal | RtType::Date | RtType::Time | RtType::DateTime
    );
    let Some(at) = t.keys[0].iter().position(|&k| k == field).filter(|_| orderable) else {
        return false;
    };
    t.keys[0][..at].iter().all(|&k| {
        let mut on_k = filters.iter().filter(|f| f.field == k);
        matches!(
            (on_k.next(), on_k.next()),
            (
                Some(FieldFilter {
                    expr: FilterExpr::Eq(_),
                    ..
                }),
                None
            )
        )
    })
}

/// A runtime error with a message the corpus pins and, where it is pinned, a code.
fn error<T>(message: String) -> Result<T, Signal> {
    error_code(message, "")
}

fn error_code<T>(message: String, code: &str) -> Result<T, Signal> {
    Err(Signal::Error(Box::new(AlError {
        message,
        code: code.into(),
        call_stack: String::new(),
        ..Default::default()
    })))
}

/// BC's line break inside error texts: a carriage return and a backslash.
const BR: &str = "\\";

/// How BC names a field type in the "must have the same type" message.
fn type_name(t: &RtType) -> String {
    match t {
        RtType::Boolean => "Boolean".into(),
        RtType::Integer => "Integer".into(),
        RtType::BigInteger => "BigInteger".into(),
        RtType::Decimal => "Decimal".into(),
        RtType::Duration => "Duration".into(),
        RtType::Date => "Date".into(),
        RtType::Time => "Time".into(),
        RtType::DateTime => "DateTime".into(),
        RtType::Guid => "Guid".into(),
        RtType::Text(_) => "Text".into(),
        RtType::Code(_) => "Code".into(),
        RtType::Option(_) => "Option".into(),
        RtType::Enum(_) => "Enum".into(),
        other => other.describe(),
    }
}

/// Types that compare against each other when a filter written for one field
/// is applied to another: text with code, otherwise the same type.
fn same_kind(a: &RtType, b: &RtType) -> bool {
    use RtType as T;
    match (a, b) {
        (T::Text(_) | T::Code(_), T::Text(_) | T::Code(_)) => true,
        (T::Enum(x), T::Enum(y)) => x == y,
        _ => std::mem::discriminant(a) == std::mem::discriminant(b),
    }
}

fn number(v: &Value) -> Option<Decimal> {
    Some(match v {
        Value::Integer(i) => Decimal::from(*i),
        Value::BigInteger(i) => Decimal::from(*i),
        Value::Decimal(d) => *d,
        Value::Duration(ms) => Decimal::from(*ms),
        _ => return None,
    })
}

/// A decimal result as a value of `ty`; whole numbers only for integral
/// types. `truncate_average` (averages): an average stored in an integral FlowField is cut
/// toward zero (corpus:"Probe CalcFields Truncate":
/// CalcFields_AverageIntoIntegerFlowField_TruncatesTowardZero, 1.5 -> 1, -1.67 -> -1).
fn to_number(d: Decimal, ty: &RtType, truncate_average: bool) -> Result<Value, Signal> {
    let d = if truncate_average && !matches!(ty, RtType::Decimal) {
        d.trunc()
    } else {
        d
    };
    match ty {
        RtType::Duration => match d.to_i64() {
            Some(ms) if d.fract() == Decimal::ZERO => Ok(Value::Duration(ms)),
            _ => unsupported(format!("{d} as a Duration")),
        },
        // A result beyond an integral field overflows (corpus:"PA CalcFields Contracts"/CalcFields_BigIntegerIntoInteger).
        RtType::Integer if d.fract() == Decimal::ZERO && d.to_i32().is_none() => {
            al_builtins::native::raise("Arithmetic operation resulted in an overflow.", "AL:Overflow")
        }
        _ => ops::convert(Value::Decimal(d), ty),
    }
}

/// The field id of `SystemRowVersion` (al-sema `members.rs`).
const SYSTEM_ROW_VERSION: u32 = 2_000_000_005;

impl Session {
    /// Whether this run has the newer behaviour of `gate` (ADR-015 3.4).
    pub(crate) fn has(&self, gate: al_version::Gate) -> bool {
        al_version::gate_on(self.engine.target.as_ref(), gate)
    }

    /// Whether `FieldRef.CalcField` of a normal field has a pinned error: Integer
    /// (corpus:"LT RfT Field Filters"/CalcField_Errors_NonFlowField) or Decimal (corpus-pr2462:"LT EXS Raise Sites"
    /// CalcFieldsNormal_AssertError `fieldref_calcfield`).
    pub(crate) fn field_ref_calc_field_of_normal_measured(&self, table: usize, pos: usize) -> bool {
        let f = &self.engine.program.objects[table].table.as_ref().expect("table").fields[pos];
        f.stored && !f.flow_filter && matches!(f.ty, RtType::Decimal | RtType::Integer)
    }

    /// Whether `CalcFields` of the field is the call corpus PR 2462 measured: a normal Decimal, Integer or Text field.
    pub(crate) fn calc_field_of_normal_measured(&self, table: usize, pos: usize) -> bool {
        let f = &self.engine.program.objects[table].table.as_ref().expect("table").fields[pos];
        f.stored && !f.flow_filter && matches!(f.ty, RtType::Decimal | RtType::Integer | RtType::Text(_))
    }

    /// Why a field cannot be handed to `CalcFields`, or `Ok` when it is a
    /// FlowField with a formula this runtime can calculate.
    pub(crate) fn check_calc_field(&mut self, table: usize, pos: usize) -> Result<(), Signal> {
        let engine = self.engine.clone();
        let schema = engine.program.objects[table].table.as_ref().expect("table");
        let f = &schema.fields[pos];
        let tcap = self.table_caption(table);
        // Corpus record/TestCalcFieldsFieldClass.Codeunit.al:76,92,108: only a FlowField
        // (or a Blob) is accepted, and the refusal names the field and its table.
        if f.stored || f.flow_filter {
            if let (true, RtType::Library(n)) = (f.stored, &f.ty) {
                return unsupported(format!(
                    "CalcFields on a {n} field (streams and media are not implemented yet)"
                ));
            }
            // Captions, not names, and code DB:Ok (corpus:"Probe CalcFields Truncate":
            // CalcFields_OnANormalField_UsesTheFieldAndTableCaptions_CodeDbOk).
            let fcap = self.field_caption(&self.engine.tables[table].clone().expect("table"), pos);
            return error_code(
                format!("The {fcap} field in the {tcap} table must be a FlowField."),
                "DB:Ok",
            );
        }
        // The user-name system FlowFields (BC 29) have no formula: the platform calculates them (`calc_value_inner`).
        if ir::user_name_field_no(f.id).is_some() {
            return Ok(());
        }
        if let Some(reason) = &f.calc_refusal {
            return unsupported(reason.clone());
        }
        // Corpus record/TestCalcFieldsFieldClass.Codeunit.al:124.
        let Some(calc) = &f.calc else {
            return error(format!(
                "You must define a CalcFormula for the {} FlowField in the {tcap} table.",
                f.name
            ));
        };
        let src = &engine.program.objects[calc.table].table.as_ref().expect("table").fields;
        match calc.method {
            ir::CalcMethod::Sum | ir::CalcMethod::Average => {
                let s = &src[calc.field.expect("sum and average have a field")];
                if !matches!(
                    s.ty,
                    RtType::Decimal | RtType::Integer | RtType::BigInteger | RtType::Duration
                ) {
                    return unsupported(format!("sum or average over a {} field", type_name(&s.ty)));
                }
                // corpus:"CFM Validation Tests"/AddLine, corpus:"CFM Validation Tests"/Record_CalcFields_Sum_FlowFieldTypeDiffersFromSource_Throws: the FlowField
                // and its source must have the very same type, refused when calculated.
                // Gate FlowFieldSumIntegerIntoBigInteger (BC 29, same file corpus:"CFM Validation Tests"/Record_CalcFields_Sum_IntegerSourceIntoBigInteger_Throws): a sum of an
                // Integer source into a BigInteger FlowField is accepted.
                let relaxed = self.has(al_version::Gate::FlowFieldSumIntegerIntoBigInteger);
                let integer_pair = |a: &RtType, b: &RtType| {
                    matches!(
                        (a, b),
                        (RtType::BigInteger, RtType::Integer) | (RtType::Integer, RtType::BigInteger)
                    )
                };
                if std::mem::discriminant(&f.ty) != std::mem::discriminant(&s.ty)
                    // BC 29 accepts the Integer/BigInteger pair in both directions, for a sum and an average
                    // (corpus:"PA CalcFields Contracts"/CalcFields_BigIntegerIntoInteger, BC29PLUS).
                    && !(relaxed && integer_pair(&f.ty, &s.ty))
                {
                    let stcap = self.table_caption(calc.table);
                    // Layout and code: corpus:"Probe CalcFields Truncate":
                    // CalcFields_TypeMismatch_FullTextAndCode.
                    return error_code(
                        format!(
                            "The following fields must have the same type:{BR}{BR}Field: {} <-- {}{BR}Table: {tcap} <-- {stcap}{BR}Type: {} <-- {}",
                            f.name,
                            s.name,
                            type_name(&f.ty),
                            type_name(&s.ty)
                        ),
                        "DB:TypeMisMatch",
                    );
                }
            }
            ir::CalcMethod::Min | ir::CalcMethod::Max | ir::CalcMethod::Lookup => {
                let s = &src[calc.field.expect("has a field")];
                // Gate FlowFieldMinMaxOverRowVersionRefused (BC 29): the aggregate comes back from
                // SQL as a timestamp and BC refuses it. lookup() still calculates. Corpus
                // corpus:"CFSF Tests"/Record_CalcFields_AggregatesSystemRowVersion, corpus:"CFSF Tests"/Record_CalcFields_SystemRowVersionNarrowedBySystemIdArm pin the
                // sentence and the Field, Type and SQL type fragments; the whole text, its backslash line
                // breaks and the code are pinned by corpus:"W4 CalcFields Tests"/SystemRowVersion_MinMax and
                // corpus:"LT PnA CF Tests"/SystemRowVersion_Aggregates_FullText.
                if calc.method != ir::CalcMethod::Lookup
                    && s.id == SYSTEM_ROW_VERSION
                    && self.has(al_version::Gate::FlowFieldMinMaxOverRowVersionRefused)
                {
                    return error_code(
                        format!(
                            "Table content in the {tcap} table on SQL Server contains a value that is not compatible with the corresponding data type that is defined for the table.{BR}{BR}Field: {}{BR}Type: {}{BR}SQL type: timestamp{BR}{BR}The table design may have been changed outside Business Central.",
                            f.name,
                            type_name(&f.ty)
                        ),
                        "NDBCS:IncompatibleSqlType",
                    );
                }
                // A lookup into an Enum field from the field of another enum is allowed (record/flowfields/
                // corpus:"LT FLEnum Lookup"; Microsoft's VAT Return Period).
                let enum_pair = matches!((&f.ty, &s.ty), (RtType::Enum(_), RtType::Enum(_)));
                // A lookup or a max of an Enum field into an Option FlowField (al-runner issue 6481; corpus writer Y20,
                // corpus:"LT Y20 FLOpt Lookup"). A min is not pinned.
                let enum_into_option = matches!((&f.ty, &s.ty), (RtType::Option(_), RtType::Enum(_)))
                    && calc.method != ir::CalcMethod::Min;
                if !same_kind(&f.ty, &s.ty)
                    && !(enum_pair && calc.method == ir::CalcMethod::Lookup)
                    && !enum_into_option
                {
                    return unsupported("min, max or lookup into a field of another type");
                }
            }
            ir::CalcMethod::Count => {
                // A BigInteger FlowField takes a count as well and holds a BigInteger (al-runner issue 6986; corpus branch
                // al-runtime-rs-staging-r6961, corpus:"LT R6986 BigInteger Count"). A Decimal one does not compile
                // (must-not-compile 2970, AL0202).
                if !matches!(f.ty, RtType::Integer | RtType::BigInteger) {
                    return unsupported("count into a field that is not an Integer");
                }
                // Gate FlowFieldCountFilterBigIntegerFromIntegerFrom29: before BC 29 a filter that links a BigInteger
                // source field to an Integer field (`Big = field(Id)`) is refused when calculated, source first
                // (corpus:"LT BM FlowField Conversions"/BM_CalcFormula_BigIntegerFilterFromInteger). Only this pair and only
                // a count are pinned.
                if !self.has(al_version::Gate::FlowFieldCountFilterBigIntegerFromIntegerFrom29) {
                    for c in &calc.conds {
                        let ir::CalcValue::Field(h) = c.value else { continue };
                        let (sf, hf) = (&src[c.field], &schema.fields[h]);
                        if matches!((&sf.ty, &hf.ty), (RtType::BigInteger, RtType::Integer)) {
                            let stcap = self.table_caption(calc.table);
                            return error_code(
                                format!(
                                    "The following fields must have the same type:{BR}{BR}Field: {} <-- {}{BR}Table: {stcap} <-- {tcap}{BR}Type: {} <-- {}",
                                    sf.name,
                                    hf.name,
                                    type_name(&sf.ty),
                                    type_name(&hf.ty)
                                ),
                                "DB:TypeMisMatch",
                            );
                        }
                    }
                }
            }
            ir::CalcMethod::Exist => {
                if !matches!(f.ty, RtType::Boolean) {
                    return unsupported("exist into a field that is not a Boolean");
                }
            }
        }
        Ok(())
    }

    pub(crate) fn table_caption(&self, table: usize) -> String {
        let t = self.engine.tables[table].clone().expect("table");
        self.caption(&t)
    }

    pub(crate) fn is_blob_field(&self, table: usize, p: usize) -> bool {
        let f = &self.engine.program.objects[table].table.as_ref().expect("table").fields[p];
        f.stored && f.ty == RtType::Library("Blob".into())
    }

    /// `CalcFields`: every named field is validated before any is calculated,
    /// and a refused call changes nothing (corpus
    /// corpus:"CFM Validation Tests"/Record_CalcFields_Sum_IntegerSourceIntoBigInteger_Throws,
    /// corpus:"CalcFields Field Class Tests"/Record_CalcFields_BlobAlongsideNormalField_ThrowsForTheNormalField).
    pub(crate) fn calc_fields(&mut self, rec: &Rec, all: &[usize]) -> Result<(), Signal> {
        self.calc_fields_asked(rec, all, Asked::Other)
    }

    /// [`Session::calc_fields`] for the caller `asked`: `Record.CalcFields` passes [`Asked::CalcFields`].
    fn calc_fields_asked(&mut self, rec: &Rec, all: &[usize], asked: Asked) -> Result<(), Signal> {
        let table = rec.borrow().table as usize;
        // Blob fields are not FlowFields: CalcFields loads their content (corpus:"Test Blob").
        let is_blob = |p: usize| {
            let f = &self.engine.program.objects[table].table.as_ref().expect("table").fields[p];
            f.stored && f.ty == RtType::Library("Blob".into())
        };
        let (blobs, positions): (Vec<usize>, Vec<usize>) = all.iter().partition(|p| is_blob(**p));
        let positions = &positions[..];
        for &p in positions {
            // The flag answers the not-classified text for a normal field (corpus PR 2462,
            // LTExRaiseSitesExcludeFlag.al `CalcFieldsNormal_AssertError`).
            if let Err(e) = self.check_calc_field(table, p) {
                return Err(if self.calc_field_of_normal_measured(table, p) {
                    al_builtins::native::flag_measured(e, ErrorOrigin::Redacted(NOT_CLASSIFIED.into()))
                } else {
                    e
                });
            }
        }
        self.load_blobs(rec, &blobs)?;
        if !blobs.is_empty() {
            self.note_blob_load_under_validate(rec);
        }
        let asked = self.temporary_call_asked(rec, asked);
        let mut fresh = Vec::new();
        for &p in positions {
            fresh.push(self.calc_value_in(rec, p, &mut Vec::new(), asked)?);
        }
        // A page background task's repeated CalcFields answers its first answer (query_cache.rs).
        let out = if blobs.is_empty() {
            self.cached_calc_fields(rec, positions, fresh)?
        } else {
            fresh
        };
        // A FlowField on a temporary record reads the persistent source table (corpus
        // corpus:"Probe CalcFields Truncate"/CalcFields_OnATemporaryRecord_ReadsThePersistentSourceTable).
        let mut r = rec.borrow_mut();
        for (&p, v) in positions.iter().zip(out) {
            r.fields[p] = v;
        }
        Ok(())
    }

    /// `Validate` on the FlowField at `pos` (corpus:"LT DI FW Write Tests"). A Count, Exist or Lookup FlowField
    /// that is no Decimal raises FlowFieldValidation (corpus:"LT DI FW Write Tests"/DI_ValidateFlowField, corpus:"LT DI FW Write Tests"/DI_FieldRefWrite, corpus:"LT DI FW Write Tests"/DI_ExistAndLookupAssigned) after its OnValidate ran with the
    /// new value: the error comes back as `Some` for the caller to raise then (corpus:"FFM Ops Tests"/FlowFieldValidate_ValueAndTrigger_Group2 CntF,
    /// `CntF.log` is `CntF=7;`; ExF and LkF alike). A Decimal Sum FlowField inserts the difference between `value` and the
    /// current sum into the source table, then holds `value` (corpus:"LT DI FW Write Tests"/DI_ValidateSumFlowFieldSourceRow, corpus:"LT DI FW Write Tests"/DI_ValidateFlowField), a negated sum with the sign
    /// turned (corpus:"FFM Ops Tests"/FlowFieldValidate_ValueAndTrigger_Group1). A Decimal FlowField with another formula raises the "must start with 'Sum(...'"
    /// error. Every other shape is refused: it is not pinned.
    pub(crate) fn validate_flowfield(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        pos: usize,
        value: Option<&Value>,
    ) -> Result<Option<Signal>, Signal> {
        let engine = self.engine.clone();
        let table = t.object as usize;
        let schema = engine.program.objects[table].table.as_ref().expect("table");
        let f = &schema.fields[pos];
        let Some(calc) = f.calc.as_ref() else {
            return unsupported(format!(
                "Validate on the FlowField {} without a formula the runtime calculates",
                f.name
            ));
        };
        use ir::CalcMethod as M;
        let decimal_sum = calc.method == M::Sum && f.ty == RtType::Decimal;
        let typed_error = matches!(
            (calc.method, &f.ty),
            (M::Count, RtType::Integer) | (M::Exist, RtType::Boolean) | (M::Lookup, RtType::Text(_) | RtType::Code(_))
        );
        // A Decimal FlowField whose formula is no sum raises and keeps its value: an average, a min, a max and a lookup,
        // negated or not (corpus:"FFM Ops Tests"/FlowFieldValidate_ValueAndTrigger_Group1 AvgF, corpus:"FFM Ops Tests"/FlowFieldValidate_ValueAndTrigger_Group2 MinF and MaxF, corpus:"FFM Ops Tests"/FlowFieldValidate_ValueAndTrigger_Group4 LkDecF and NLkDecF,
        // with a value and without). The text is pinned, the code is not, so GetLastErrorCode is refused. None of the pinned
        // fields has an OnValidate trigger, so whether one runs first is not pinned.
        let not_a_sum = f.ty == RtType::Decimal && matches!(calc.method, M::Average | M::Min | M::Max | M::Lookup);
        if not_a_sum {
            if f.name != self.field_caption(t, pos) || t.name != self.caption(t) {
                return unsupported("the FlowField formula error of a field or table with a caption (not pinned)");
            }
            if self.validate_is_hooked(t, f)? {
                return unsupported(format!(
                    "Validate on the FlowField {}, which is no sum and has an OnValidate trigger or subscriber (whether it runs before the error is not pinned)",
                    f.name
                ));
            }
            return Err(Signal::Error(Box::new(AlError {
                message: format!(
                    "The Calculation formula for the {} FlowField in the {} table must start with 'Sum(...'.",
                    f.name, t.name
                ),
                code: al_builtins::native::UNPINNED_ERROR.into(),
                call_stack: String::new(),
                ..Default::default()
            })));
        }
        if !decimal_sum && !typed_error {
            return unsupported(format!(
                "Validate on the FlowField {} of type {} with this CalcFormula method (not pinned)",
                f.name,
                f.ty.describe()
            ));
        }
        if typed_error {
            // The text names the field and the table; whether by name or caption is not pinned where they differ.
            let (field, caption) = (f.name.clone(), self.field_caption(t, pos));
            let table_caption = self.caption(t);
            if field != caption || t.name != table_caption {
                return unsupported("the FlowFieldValidation error of a field or table with a caption (not pinned)");
            }
            return Ok(Some(crate::transactions::al_error_code(
                &format!(
                    "The type of the {field} FlowField in the {} table must be Decimal.",
                    t.name
                ),
                "FlowFieldValidation",
            )));
        }
        // The one-argument Validate takes the value the variable holds: 0 without CalcFields, the sum after it, or an assigned
        // value (DiFwWriteTests.al:860-926, QB_ValidateOneArgFlowFieldWithOnValidate).
        let held = rec.borrow().fields[pos].clone();
        let new = ops::convert(value.cloned().unwrap_or(held), &f.ty)?;
        let refuse = |why: &str| unsupported(format!("Validate on the Sum FlowField {}: {why} (not pinned)", f.name));
        if rec.borrow().temporary || rec.borrow().company.is_some() {
            return refuse("a temporary record or another company");
        }
        if f.relation {
            return refuse("a FlowField with a relation");
        }
        let src_t = self.engine.tables[calc.table].clone().expect("table");
        if src_t.keys[0].len() != 1 || src_t.fields[src_t.keys[0][0]].ty != RtType::Integer {
            return refuse("a source table whose key is not one Integer field");
        }
        let _ = new;
        Ok(None)
    }

    /// The end of a Validate on a FlowField, after its OnValidate ran: raises `error`, the one [`Session::validate_flowfield`]
    /// held back, with the variable holding the value from before the call again (corpus:"FFM Ops Tests"/FlowFieldValidate_ValueAndTrigger_Group2 `CntF.value` is 4 after
    /// Validate with 7; corpus:"LT DI FW Write Tests"/QB_ValidateOneArgFlowFieldWithOnValidate, corpus:"LT DI FW Write Tests"/QB_ValidateOneArgFlowFieldWithOnValidate#'count value' `count value` 0 for a field that was not calculated); else writes the
    /// difference of a Decimal Sum FlowField.
    pub(crate) fn finish_flowfield_validate(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        pos: usize,
        error: Option<Signal>,
        value: Option<Value>,
        old_value: Value,
    ) -> Result<(), Signal> {
        if let Some(e) = error {
            rec.borrow_mut().fields[pos] = old_value;
            return Err(e);
        }
        let target = ops::convert(value.unwrap_or(old_value), &t.fields[pos].ty)?;
        if ops::compare(&rec.borrow().fields[pos], &target).ok() != Some(Ordering::Equal) {
            return unsupported("an OnValidate that changes the value of the Sum FlowField it validates (not pinned)");
        }
        self.write_sum_difference(rec, t, pos, target)
    }

    /// Whether a Validate of `f` runs code: an OnValidate trigger of the table or a table extension, or a subscriber to its
    /// validate events.
    fn validate_is_hooked(&mut self, t: &TableDef, f: &ir::Field) -> Result<bool, Signal> {
        let (before, after) = self.ext_validate_order(t, f)?;
        Ok(f.on_validate.is_some()
            || !before.is_empty()
            || !after.is_empty()
            || self.listened(t, "onbeforevalidateevent", Some(&f.name))?
            || self.listened(t, "onaftervalidateevent", Some(&f.name))?)
    }

    /// After the OnValidate of a Decimal Sum FlowField (`validate_flowfield` checked it): inserts the difference between
    /// `target` and the current sum into the source table, with Insert(true): the source table's OnInsert runs after the
    /// FlowField's OnValidate (corpus:"LT CF Page Leads"/EditableFlowField_SetValue, `Amount.OnValidate:50/30,Entry.OnInsert`).
    pub(crate) fn write_sum_difference(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        pos: usize,
        target: Value,
    ) -> Result<(), Signal> {
        let engine = self.engine.clone();
        let table = t.object as usize;
        let schema = engine.program.objects[table].table.as_ref().expect("table");
        let f = &schema.fields[pos];
        let calc = f.calc.as_ref().expect("checked by validate_flowfield");
        let refuse = |why: &str| unsupported(format!("Validate on the Sum FlowField {}: {why} (not pinned)", f.name));
        let src_t = self.engine.tables[calc.table].clone().expect("table");
        let new = target;
        // The values of the new row: the where-fields that name a normal field of the record take its value; one that names a
        // FlowFilter takes the filter's value or the start of its range, and nothing when no filter is set (corpus:"LT DI FW Write Tests"/DI_ValidateSumFlowFieldSourceRow).
        let mut sets: Vec<(usize, Value)> = Vec::new();
        for c in &calc.conds {
            let sty = &src_t.fields[c.field].ty;
            let ir::CalcValue::Field(q) = &c.value else {
                return refuse("a where-condition other than field()");
            };
            let pf = &schema.fields[*q];
            if pf.flow_filter {
                let filter = rec
                    .borrow()
                    .filters
                    .iter()
                    .filter(|x| x.field == *q)
                    .map(|x| x.expr.clone())
                    .collect::<Vec<_>>();
                match filter.as_slice() {
                    [] => {}
                    [FilterExpr::Eq(v)] | [FilterExpr::Range(Some(v), Some(_))] => {
                        sets.push((c.field, ops::convert(v.clone(), sty)?))
                    }
                    _ => return refuse("a FlowFilter that is not one value or a closed range"),
                }
            } else if pf.stored {
                sets.push((c.field, ops::convert(rec.borrow().fields[*q].clone(), sty)?));
            } else {
                return refuse("a where-condition on a FlowField");
            }
        }
        let current = {
            self.check_calc_field(table, pos)?;
            self.calc_value(rec, pos)?
        };
        let (Value::Decimal(cur), Value::Decimal(target)) = (&current, &new) else {
            return refuse("a sum that is not a Decimal");
        };
        // A negated sum holds the value too: the new row takes the difference with the sign turned, so `-sum` is the value
        // afterwards (corpus:"FFM Ops Tests"/FlowFieldValidate_ValueAndTrigger_Group1 NSumF: Validate with 5.5, CalcFields gives 5.5;
        // al-runner issue 7422).
        // Pinned with the sum at 0 (Validate with 5.5) and with the value 0 (Validate without a value while the FlowField is
        // 5.5: CalcFields gives 0, corpus:"FFM Ops Tests"/FlowFieldValidate_ValueAndTrigger_Group1). A value and a sum that are both not 0 are not pinned.
        if calc.negate && !cur.is_zero() && !target.is_zero() {
            return refuse("a negated sum whose current value and new value are both not 0");
        }
        let diff = if calc.negate { *cur - *target } else { *target - *cur };
        // No row when the value is the sum already (corpus:"LT DI FW Write Tests"/DI_ValidateSumFlowFieldSourceRow `p1 same src`).
        if !diff.is_zero() {
            let Some(at) = calc.field else {
                return refuse("a sum without a field");
            };
            let cx = self.cx_for(rec, &src_t)?;
            let key = src_t.keys[0][0];
            let last = self
                .store
                .next(
                    &cx,
                    &src_t,
                    &Scan {
                        key: 0,
                        filters: &[],
                        ascending: false,
                        after: None,
                    },
                )
                .map_err(|e| Signal::unsupported(format!("store error {e}")))?;
            // The next entry number after the last row (corpus:"LT DI FW Write Tests"/DI_ValidateSumFlowFieldSourceRow `101` after `100`); an empty table is not pinned.
            let Some(Value::Integer(last)) = last.map(|r| r[key].clone()) else {
                return refuse("an empty source table");
            };
            let Value::Record(row) = self.default_value(&RtType::Record(calc.table as u32, false)) else {
                return refuse("a source record");
            };
            {
                let mut r = row.borrow_mut();
                r.fields[key] = Value::Integer(last + 1);
                for (p, v) in sets {
                    r.fields[p] = v;
                }
                r.fields[at] = ops::convert(Value::Decimal(diff), &src_t.fields[at].ty)?;
            }
            self.record_op(RecordOp::Insert, &row, &mut [Value::Boolean(true)])?;
        }
        rec.borrow_mut().fields[pos] = new;
        Ok(())
    }

    /// Calculates the FlowField at `pos` of `rec` from the table as it is now.
    /// Whether the source table holds a row for the FlowField of `rec`, under the formula's filters. A sum, average, min or max
    /// over no row is NULL in SQL and `CalcFields` shows 0; a query that averages, takes the minimum or the maximum of such a
    /// column leaves the NULL out (corpus:"LT QFlowB AvgMinMax Test":
    /// Average_NoFlowFilter_GroupedByGroupCode `B|10`, Min_NoFlowFilter_GroupedByGroupCode, Min_FlowFilterRange_GroupedByGroupCode).
    pub(crate) fn calc_has_source_rows(&mut self, rec: &Rec, pos: usize) -> Result<bool, Signal> {
        let engine = self.engine.clone();
        let table = rec.borrow().table as usize;
        let f = &engine.program.objects[table].table.as_ref().expect("table").fields[pos];
        let Some(calc) = f.calc.as_ref() else { return Ok(true) };
        if !matches!(
            calc.method,
            ir::CalcMethod::Sum | ir::CalcMethod::Average | ir::CalcMethod::Min | ir::CalcMethod::Max
        ) {
            return Ok(true);
        }
        let filters = self.calc_filters(rec, calc, &mut Vec::new())?;
        let src_t = self.engine.tables[calc.table].clone().expect("table");
        self.crm_source_refused(&src_t, "a FlowField")?;
        if self.permission_checks() {
            self.permission_gate_flowfield(rec, calc.table, &[])?;
        }
        let cx = self.cx_for(rec, &src_t)?;
        self.refuse_filter_over_rolled(&cx, &src_t, &filters)?;
        self.store
            .exists(&cx, &src_t, &filters)
            .map_err(|e| Signal::unsupported(format!("store error {e}")))
    }

    /// The value of FlowField `pos` of `rec`.
    pub(crate) fn calc_value(&mut self, rec: &Rec, pos: usize) -> Result<Value, Signal> {
        self.calc_value_in(rec, pos, &mut Vec::new(), Asked::Other)
    }

    /// The value of FlowField `pos` of `rec` while the FlowFields on `stack` are being calculated; `asked` says who asks for it.
    fn calc_value_in(&mut self, rec: &Rec, pos: usize, stack: &mut CalcStack, asked: Asked) -> Result<Value, Signal> {
        let table = rec.borrow().table as usize;
        if let Some(at) = stack.iter().position(|f| f.table == table && f.field == pos) {
            // A cycle through the condition FlowField of a source row (the same table or another one) has no pinned error: it
            // used to recurse until the native stack overflowed (al-runner issue 7623).
            if asked == Asked::SourceRow || stack[at + 1..].iter().any(|f| f.asked == Asked::SourceRow) {
                return unsupported(
                    "a FlowField that needs itself through the condition FlowField of a source row (BC's error is not pinned)",
                );
            }
            // corpus:"CFV Tests"/Record_CalcFields_SelfReferencingFormula_RaisesTheRecursionError, corpus:"CFV Tests"/Record_CalcFields_MutuallyReferencingFormulas_RaiseTheRecursionError: a formula that needs itself, directly or
            // through another FlowField of the same record, is a recursion error. Real BC runs out of stack:
            // corpus:"Probe CalcFields Truncate": CalcFields_SelfReferencingFormula_FullTextAndCode.
            return error_code(
                "There is insufficient memory to execute this function. This can be caused by recursive function calls. Contact your system administrator.".into(),
                "StackOverflow",
            );
        }
        stack.push(CalcFrame {
            table,
            field: pos,
            temporary: rec.borrow().temporary,
            asked,
        });
        let r = self.calc_value_inner(rec, pos, stack);
        stack.pop();
        r
    }

    fn calc_value_inner(&mut self, rec: &Rec, pos: usize, stack: &mut CalcStack) -> Result<Value, Signal> {
        let engine = self.engine.clone();
        let table = rec.borrow().table as usize;
        let f = &engine.program.objects[table].table.as_ref().expect("table").fields[pos];
        // The user-name system FlowFields: the user name or full name of the user in SystemCreatedBy / SystemModifiedBy, a
        // lookup in the User table (corpus:"W6 System Field Stamps"/UserNameSystemFields_NormalAndTemporaryRecord; the filters on them:
        // corpus:"LT Y64 UN Filter Tests").
        if let Some(no) = ir::user_name_field_no(f.id) {
            let (name, _) = crate::platform::user_name_system_field(no).expect("2000000005 to 2000000008");
            return Ok(Value::Text(self.user_name_field_value(rec, no, name)?.into()));
        }
        let calc = f.calc.as_ref().expect("checked by check_calc_field");
        let filters = self.calc_filters(rec, calc, stack)?;
        let src_t = self.engine.tables[calc.table].clone().expect("table");
        self.crm_source_refused(&src_t, "a FlowField")?;
        // The source table is read even when the record holding the FlowField is temporary.
        self.note_indirect_read(src_t.object);
        self.unseeded_read(&src_t, rec.borrow().temporary, "a FlowField")?;
        // A CalcFields of the source table's own record raised a deferred Insert error before this (`record_op_inner`).
        self.refuse_read_while_deferred(calc.table, "a FlowField read")?;
        self.note_indirect_read_of_queue(calc.table, rec.borrow().company.as_deref(), true, "a FlowField read")?;
        // ADR-062: a FlowField reads its source table indirectly (corpus:"LT CP Permission Leads"/CalcField_FieldRefIf_NoRead, corpus:"LT CP Permission Leads"/CalcField_RecordIf_NoRead, corpus:"LT CP Permission Leads"/CalcField_TryFunction_NoRead, corpus:"LT CP Permission Leads"/CalcField_RecordIf_NoRead_EmptyTable, corpus:"LT CP Permission Leads"/CalcField_IndirectRead, corpus:"LT CP Permission Leads"/CalcField_NoMock).
        if self.permission_checks() {
            self.permission_gate_flowfield(rec, calc.table, stack)?;
        }
        let cx = self.cx_for(rec, &src_t)?;
        self.refuse_filter_over_rolled(&cx, &src_t, &filters)?;
        let src_fields = &engine.program.objects[calc.table].table.as_ref().expect("table").fields;
        let (stored, flow): (Vec<FieldFilter>, Vec<FieldFilter>) = filters
            .iter()
            .cloned()
            .partition(|c| src_fields[c.field].stored || src_fields[c.field].flow_filter);
        // A page background task's worker does not see the rows the test session's insert queue holds (records/insert_buffer.rs).
        let company = rec.borrow().company.clone();
        let hidden = self.hide_queued_in_view(&[(&src_t, company, cx.clone())], "a FlowField read")?;
        let tally = if flow.is_empty() {
            self.tally_stored(&cx, &src_t, &filters, calc)
        } else {
            self.tally_source_rows(rec, &cx, &src_t, &stored, &flow, calc, stack)
        };
        self.show_queued_to_test_session(hidden);
        self.aggregate(f, calc, tally?, !flow.is_empty())
    }

    /// The rows of the source table that pass `filters`, read from the store: a count and an exist ask the store, a lookup reads
    /// the first row, and a min or max the first or last row when the primary key orders the rows by the field.
    fn tally_stored(
        &mut self,
        cx: &al_data::AccessContext,
        src_t: &TableDef,
        filters: &[FieldFilter],
        calc: &ir::CalcFormula,
    ) -> Result<Tally, Signal> {
        use ir::CalcMethod as M;
        let store_err = |e: al_data::StoreError| Signal::unsupported(format!("store error {e}"));
        let first = |s: &mut Self, ascending: bool| {
            s.store
                .next(
                    cx,
                    src_t,
                    &Scan {
                        key: 0,
                        filters,
                        ascending,
                        after: None,
                    },
                )
                .map_err(store_err)
        };
        let mut tally = Tally::default();
        let engine = self.engine.clone();
        match calc.method {
            M::Count => tally.n = self.store.count(cx, src_t, filters).map_err(store_err)? as i64,
            M::Exist => tally.n = i64::from(first(self, true)?.is_some()),
            // Lookup reads the first matching row in primary key order (corpus
            // corpus:"Probe CalcFields Truncate": CalcFields_Lookup_OverSeveralRows_ReadsTheFirstInPrimaryKeyOrder),
            // so it needs one row. When the primary key already orders the rows by the field, so do min (the first row) and max
            // (the last row): no need to walk millions of rows of a computed table such as Date
            // (corpus:"Test Date Virtual Table FF"/FlowField_ExistOverDate_AnswersPerPeriodTypeNotPerDay, corpus:"Test Date Virtual Table FF"/FlowField_CountOverInteger_RangeOpenAtTheHighEnd_StopsAtThePlatformClamp).
            M::Lookup => {
                if let Some(row) = first(self, true)? {
                    tally.add(&engine, calc, &row)?;
                }
            }
            M::Min | M::Max if key_ordered_by(src_t, filters, calc.field.expect("field")) => {
                if let Some(row) = first(self, calc.method != M::Max)? {
                    tally.add(&engine, calc, &row)?;
                }
            }
            M::Sum | M::Average | M::Min | M::Max => {
                self.each_row(cx, src_t, filters, |row| tally.add(&engine, calc, row))?
            }
        }
        Ok(tally)
    }

    /// The rows of the source table that pass the `stored` filters and whose condition FlowFields match `flow`. Count, exist
    /// and lookup are pinned (record/flowfields/CalcFormulaDateLiteral.al:76-95, :243-280
    /// EqualsEmptyDate_Chained_GroupOverFlowField: filter(true) on an exist, filter(0) and filter(> 0) on a count), and so are
    /// sum, -sum, average, min and max over the rows that pass (record/flowfields/Y17SumWhereFlowField.al:197, :227; a condition
    /// FlowField with an unset FlowFilter in its own formula filters nothing and a condition on a sum FlowField works the same,
    /// :303). A sign on another method is not pinned.
    #[allow(clippy::too_many_arguments)]
    fn tally_source_rows(
        &mut self,
        rec: &Rec,
        cx: &al_data::AccessContext,
        src_t: &TableDef,
        stored: &[FieldFilter],
        flow: &[FieldFilter],
        calc: &ir::CalcFormula,
        stack: &mut CalcStack,
    ) -> Result<Tally, Signal> {
        use ir::CalcMethod as M;
        if calc.negate && calc.method != M::Sum {
            return unsupported(
                "a signed CalcFormula other than sum with a condition on a FlowField of its source table (not pinned)",
            );
        }
        let mut rows = Vec::new();
        self.each_row(cx, src_t, stored, |row| {
            rows.push(row.to_vec());
            Ok(())
        })?;
        let mut tally = Tally::default();
        let engine = self.engine.clone();
        for row in rows {
            let Value::Record(probe) = self.default_value(&RtType::Record(calc.table as u32, false)) else {
                return unsupported("a source record of a FlowField");
            };
            {
                let mut p = probe.borrow_mut();
                p.fields = row.clone().into();
                p.company = rec.borrow().company.clone();
            }
            let mut pass = true;
            for c in flow {
                self.check_calc_field(calc.table, c.field)?;
                let v = self.calc_value_in(&probe, c.field, stack, Asked::SourceRow)?;
                if !c.expr.matches(&v)? {
                    pass = false;
                    break;
                }
            }
            if pass {
                tally.add(&engine, calc, &row)?;
                if matches!(calc.method, M::Exist | M::Lookup) {
                    break;
                }
            }
        }
        Ok(tally)
    }

    /// The value of FlowField `f` from what its rows came to. `over_conditions` when a condition on a FlowField of the source
    /// table chose the rows: the value exceptions below are not pinned there (al-runner issue 7623; probe
    /// record/flowfields/FlowFieldValidateKeysAndConditions.al `FlowFieldCondition_*` queued) and are refused.
    fn aggregate(
        &mut self,
        f: &ir::Field,
        calc: &ir::CalcFormula,
        tally: Tally,
        over_conditions: bool,
    ) -> Result<Value, Signal> {
        use ir::CalcMethod as M;
        let value = match calc.method {
            M::Count => {
                let n = if calc.negate { -tally.n } else { tally.n } as i32;
                if f.ty == RtType::BigInteger {
                    Value::BigInteger(i64::from(n))
                } else {
                    Value::Integer(n)
                }
            }
            // A leading '-' on an exist is a logical NOT (corpus:"CFS Tests"/SignedExistFormulaNegatesTheBoolean).
            M::Exist => Value::Boolean((tally.n > 0) != calc.negate),
            M::Sum | M::Average => {
                // Over no row both are 0 (corpus:"LT Y17 SW Tests"/CalcSumWhereFlowField_OtherMethods, header C).
                let mut d = match (calc.method, tally.n) {
                    (M::Sum, _) | (_, 0) => tally.sum,
                    (_, n) => tally.sum / Decimal::from(n),
                };
                if calc.negate {
                    d = -d;
                }
                // Corpus record/TestCalcFormulaMinMaxAvgTests.Codeunit.al:115: an Integer average of 5.25 or 0.25 is stored as 5
                // and 0; only fractions below one half are pinned (truncation and rounding agree there).
                return to_number(d, &f.ty, calc.method == M::Average);
            }
            M::Min | M::Max | M::Lookup => {
                // A sign on a lookup of a RecordId gives the stored RecordId unchanged (record/flowfields/
                // corpus:table:"REC Signed RecordId Row", corpus:"REC Signed RecordId Tests"/CalcFormula_SignedRecordIdLookup_ReturnsStoredTarget, corpus pull request
                // 1199, al-runner issue 7266). A sign on min or max, or on a lookup of any other type, is not pinned.
                let signed_record_id = calc.method == M::Lookup
                    && matches!(f.ty, RtType::Library(al_builtins::library_kind::LibraryKind::RecordId));
                if calc.negate && !signed_record_id {
                    return unsupported("a sign on min, max or lookup");
                }
                let at = calc.field.expect("field");
                let src_ty = self.engine.program.objects[calc.table]
                    .table
                    .as_ref()
                    .expect("table")
                    .fields[at]
                    .ty
                    .clone();
                // Before BC 29 a max of an Enum field into an Option FlowField keeps the Enum member, and no row gives the
                // Enum's first member; from BC 29 it is an Option ordinal (corpus:"LT Y20 FLOpt Lookup"/Y20_Max_EnumIntoOption_Result,
                // `#if BC29PLUS`; al-runner issue 6481).
                if calc.method == M::Max
                    && matches!((&f.ty, &src_ty), (RtType::Option(_), RtType::Enum(_)))
                    && !self.has(al_version::Gate::ProbedValuesDifferFrom29)
                {
                    if over_conditions {
                        return refuse_combined();
                    }
                    return Ok(tally.best.unwrap_or_else(|| self.default_value(&src_ty)));
                }
                // Nothing matched: the type default (corpus:"CFM Tests"/Record_CalcFields_Average_FlowFieldTypeDiffersFromSource_Throws). A Time held past
                // the day reads 00:00:00 (`sqltime::read_back`).
                match tally.best {
                    Some(v) => crate::sqltime::read_back_value(v),
                    None => self.default_value(&f.ty),
                }
            }
        };
        self.finish_value(value, f, calc, over_conditions)
    }

    /// `value` fitted to FlowField `f`, with the pinned exceptions of a lookup.
    fn finish_value(
        &self,
        value: Value,
        f: &ir::Field,
        calc: &ir::CalcFormula,
        over_conditions: bool,
    ) -> Result<Value, Signal> {
        // A lookup into an Enum field of another enum keeps the looked-up member as it is: `Zero` stays `Zero` and `Five`
        // (an ordinal the FlowField's enum lacks) stays `Five` (corpus record/flowfields/
        // corpus:"LT FLEnum Lookup": Lookup_MembersPresentInBoth_Result, Lookup_MemberOnlyInSource_Result).
        // A lookup of an Enum field into an Option FlowField keeps the Enum member too: Format shows the Enum's name, also for an
        // ordinal the Option lacks (corpus:"LT Y20 FLOpt Lookup"/Y20_Lookup_EnumIntoOption_Ordinal, corpus:"LT Y20 FLOpt Lookup"/Y20_Lookup_OrdinalTheOptionLacks_Result; al-runner issue 6481).
        let keeps_member = matches!((&value, &f.ty), (Value::Enum(from, _), RtType::Enum(to)) if from != to)
            || (calc.method == ir::CalcMethod::Lookup
                && matches!((&value, &f.ty), (Value::Enum(..), RtType::Option(_))));
        if keeps_member {
            return if over_conditions { refuse_combined() } else { Ok(value) };
        }
        // A value longer than the FlowField: a lookup of a Text source into a shorter Text FlowField keeps the whole value,
        // with no error and no truncation (corpus:"LT BM FlowField Conversions"/BM_LookupFlowField_ShorterThanSource,
        // BM_LookupFlowField_ShorterThanSource `short_30_chars`, fields at corpus:table:"LT BM FF Host"). Any other pair (Code, min or max) is
        // not pinned.
        match ops::convert(value.clone(), &f.ty) {
            Err(Signal::Error(e)) if e.code == "StringLengthExceeded" => {
                let source_text = calc.field.is_some_and(|at| {
                    matches!(
                        self.engine.program.objects[calc.table]
                            .table
                            .as_ref()
                            .expect("table")
                            .fields[at]
                            .ty,
                        RtType::Text(_)
                    )
                });
                if calc.method == ir::CalcMethod::Lookup && matches!(f.ty, RtType::Text(_)) && source_text {
                    return if over_conditions { refuse_combined() } else { Ok(value) };
                }
                unsupported(
                    "a min, max or lookup FlowField value longer than the field (only a Text lookup into Text is pinned)",
                )
            }
            other => other,
        }
    }

    /// The source-table filters of a formula's where-conditions for `rec`, as the source table's columns compare them: a Sum or Count over a
    /// Decimal field sees the row stored cut (`decimal_column::read_filters`; cells `Flow` `sum_k28` 10, `cnt_k28` 1, `flowfilter_*`).
    /// A Lookup fetches its row, so a one-value condition on the whole primary key compares the value as given and finds nothing, while
    /// Exist, Min, Max, Average, Sum and Count compare it cut (corpus-pr2655:"DKR FlowField Tests"
    /// `FlowFieldLookup_WholePrimaryKeyFindsNothing`, `FlowField_LongValueCutToTwentyDecimals_FindsRowTwo`).
    fn calc_filters(
        &mut self,
        rec: &Rec,
        calc: &ir::CalcFormula,
        stack: &mut CalcStack,
    ) -> Result<Vec<FieldFilter>, Signal> {
        let mut filters = self.calc_filters_as_set(rec, calc, stack)?;
        if let (Some(t), Some(schema)) = (
            self.engine.tables[calc.table].as_ref(),
            self.engine.program.objects[calc.table].table.as_ref(),
        ) {
            let set = calc.method != ir::CalcMethod::Lookup;
            crate::decimal_column::read_filters(t, schema, &mut filters, Some(set))?;
        }
        Ok(filters)
    }

    /// The source-table filters of a formula's where-conditions for `rec`, with the values as the formula gives them.
    fn calc_filters_as_set(
        &mut self,
        rec: &Rec,
        calc: &ir::CalcFormula,
        stack: &mut CalcStack,
    ) -> Result<Vec<FieldFilter>, Signal> {
        for a in &calc.assumes {
            al_builtins::assumptions::assume(*a);
        }
        let engine = self.engine.clone();
        let table = rec.borrow().table as usize;
        let own = &engine.program.objects[table].table.as_ref().expect("table").fields;
        let src = &engine.program.objects[calc.table].table.as_ref().expect("table").fields;
        let language = al_builtins::format::FormatCtx::language(self);
        let enums = |id: u32| crate::views::enum_filter_members(&engine.program.objects[id as usize], language);
        // `@` alone and `<>@` alone on a Code field are measured in a CalcFormula's filter('@') and filter('<>@') and in its
        // field(filter()) of a normal field (`filter_at_sign`, AtSignAloneReads.al:558, :579, :752; AtSignAloneTypes.al:1027, :1041).
        let parse = |text: &str, ty: &RtType| {
            parse_filter_both_at_signs_measured(text, &[], ty, &enums)
                .map_err(|e| Signal::unsupported(format!("CalcFormula filter: {e}")))
        };
        // The flow filter the caller set on field `q`, if any. `@` alone and `<>@` alone in it are measured through field() and
        // through field(filter()) (BgTaskQueryCache.al:5753, :5767; AtSignAloneReads.al:598, :904, :928).
        let flow = |q: usize| {
            rec.borrow()
                .filters
                .iter()
                .find(|x| x.field == q)
                .map(|x| x.expr.clone())
        };
        // (source field, filter, replaces other conditions on that field)
        let mut parts: Vec<(usize, FilterExpr, bool)> = Vec::new();
        for c in &calc.conds {
            let sty = &src[c.field].ty;
            match &c.value {
                ir::CalcValue::Const(k) => {
                    parts.push((c.field, FilterExpr::Eq(ops::convert(crate::constant(k), sty)?), false));
                }
                ir::CalcValue::Filter(text) => {
                    // A new type or method is measured only through direct Record.CalcFields on a stored host
                    // (AtSignAloneTypes.al:651-:905); main's sum shapes keep their old readers. An Option or Enum field's
                    // error lists the captions TestField shows (`members_of_field`, which refuses translated ones).
                    let field = &src[c.field];
                    let main_reader = calc.method == ir::CalcMethod::Sum
                        && (matches!(sty, RtType::Date | RtType::Integer | RtType::Decimal | RtType::Boolean)
                            || matches!(sty, RtType::Option(_))
                                && al_builtins::filter::shows_member_names(&field.properties));
                    let at_sign = matches!(text.as_str(), "@" | "<>@");
                    let direct_calc_fields =
                        stack.last().is_some_and(|f| f.asked == Asked::CalcFields) && !rec.borrow().temporary;
                    let other_source = !matches!(sty, RtType::Code(_) | RtType::Text(_));
                    if at_sign && other_source && !main_reader && !direct_calc_fields {
                        return unsupported(format!(
                            "a reader of the CalcFormula filter '{text}' over a {} field that no cell measures (AtSignAloneTypes.al:651-:905; direct Record.CalcFields on a stored host only)",
                            sty.describe()
                        ));
                    }
                    let captions = || {
                        let def = engine.tables[calc.table].clone().expect("table");
                        let members = self.members_of_field(&def, c.field)?;
                        Ok(members
                            .map(|(_, m)| m.into_iter().map(|(_, _, caption)| caption).collect())
                            .unwrap_or_default())
                    };
                    match calc_formula_at_sign_other_source(
                        text,
                        sty,
                        self.global_language(),
                        match calc.method {
                            ir::CalcMethod::Sum => OtherSourceAtSignMethod::Sum,
                            ir::CalcMethod::Count => OtherSourceAtSignMethod::Count,
                            _ => OtherSourceAtSignMethod::Other,
                        },
                        captions,
                    )? {
                        Some(OtherSourceAtSign::Rows(true)) => {}
                        Some(OtherSourceAtSign::Rows(false)) => {
                            parts.push((c.field, FilterExpr::Or(Vec::new()), false))
                        }
                        Some(OtherSourceAtSign::Error { message, code }) => {
                            return Err(crate::transactions::al_error_code(&message, code));
                        }
                        None => parts.push((c.field, parse(text, sty)?, false)),
                    }
                }
                ir::CalcValue::Field(q) => {
                    let pf = &own[*q];
                    if pf.flow_filter {
                        // corpus:"CFF Tests"/Record_CalcFields_FieldFlowFilter_AppliesTheCallersFilterToTheSourceRows: the
                        // caller's whole filter applies; none set means no constraint.
                        if let Some(e) = flow(*q) {
                            if !same_kind(&pf.ty, sty) {
                                return unsupported("a flow filter of another type than the source field");
                            }
                            parts.push((c.field, e, false));
                        }
                    } else if !pf.stored {
                        // corpus:"CFV Tests"/Record_CalcFields_FieldOnAFlowField_DriverNotCalculatedFirst_StillFilters: a
                        // FlowField on the other side is calculated first, not read from the buffer.
                        self.check_calc_field(table, *q)?;
                        let v = self.calc_value_in(rec, *q, stack, Asked::Other)?;
                        parts.push((c.field, FilterExpr::Eq(ops::convert(v, sty)?), false));
                    } else {
                        let v = rec.borrow().fields[*q].clone();
                        parts.push((c.field, FilterExpr::Eq(ops::convert(v, sty)?), false));
                    }
                }
                ir::CalcValue::UpperLimit(q) => {
                    if !own[*q].flow_filter {
                        return unsupported("upperlimit() of a field that is not a flow filter");
                    }
                    // corpus:"CFF Tests"/Record_CalcFields_FieldUpperLimit_AppliesOnlyTheUpperBoundOfTheFlowFilter: only the
                    // upper bound of the caller's range; none set means none.
                    match flow(*q) {
                        None => {}
                        Some(FilterExpr::Range(_, Some(hi))) => {
                            parts.push((c.field, FilterExpr::Range(None, Some(hi)), false));
                        }
                        // A filter of one value is its own upper limit, and so is `<=` a value (corpus:"LT UL Upper Limit":
                        // UpperLimit_OneValue `setfilter_format_d`, `setfilter_le_d`).
                        Some(FilterExpr::Eq(hi) | FilterExpr::Le(hi)) => {
                            parts.push((c.field, FilterExpr::Range(None, Some(hi)), false));
                        }
                        // An open end, `<`, `>`, `<>` and several values are more than one range (corpus:"LT UL Upper Limit":
                        // UpperLimit_OneValue `setfilter_lt_d`, UpperLimit_OpenAndEmpty). The code is DB:NotIntervalFilter
                        // (corpus:"LT AD UL Error Code"/UpperLimit_MoreThanOneRange_ErrorCode, corpus:"LT AD UL Error Code"/UpperLimit_ErrorCode_ThenClear).
                        Some(
                            e @ (FilterExpr::Range(Some(_), None)
                            | FilterExpr::Lt(_)
                            | FilterExpr::Gt(_)
                            | FilterExpr::Ne(_)
                            | FilterExpr::Or(_)),
                        ) => {
                            let text = self.filter_text(&e)?;
                            let t = self.table(rec)?;
                            return Err(crate::transactions::al_error_code(
                                &format!(
                                    "The filter expression \"{text}\" applied to the field {} in the {} table results in more than one range.",
                                    self.field_caption(&t, *q),
                                    self.caption(&t)
                                ),
                                "DB:NotIntervalFilter",
                            ));
                        }
                        Some(_) => return unsupported("upperlimit() of a filter that is not a range"),
                    }
                }
                ir::CalcValue::FieldFilter(q) if own[*q].flow_filter => {
                    // `field(filter(F))` over a FlowFilter: the caller's filter on F applies, and none set means no constraint
                    // (corpus:table:"FFM SumAvg Header", corpus:"FFM SumAvg Tests"/FlowFieldSum_WhereFieldFilter_UnsetAndSet and corpus:table:"FFM CountExist Header", corpus:"FFM CountExist Tests"/FlowFieldCount_WhereConstFieldFilter_Values, corpus:"FFM CountExist Tests"/FlowFieldCount_WhereFieldFilter_UnsetAndSet: an Integer range, a
                    // Decimal `>=`, a Date range of two dates, a Code value, an Option value, two Enum values, two Text values).
                    // On a Date FlowFilter the pinned forms are one date (SetRange, `%1`, the date's text, `=%1`), a closed, open or
                    // reversed range, `>`, `<`, `<>`, the blank date, two quotes and a list of dates and ranges, alone and beside a
                    // Code FlowFilter (al-runner issue 7433; corpus:"REC FfDate Tests"/DateFlowFilter_NotSet_AndOneDate, corpus:"REC FfDate Tests"/DateFlowFilter_Ranges,
                    // corpus:"REC FfDate Tests"/DateFlowFilter_ListsNotEqualAndBlank, corpus:"REC FfDate Tests"/DateFlowFilter_WithCodeFlowFilter). Other forms (`>=`, `<=`, `&`, ...) are not pinned. Another type is not pinned.
                    let pf = &own[*q];
                    match (&pf.ty, flow(*q)) {
                        (_, None) => {}
                        (RtType::Date, Some(e)) if !date_flow_filter_pinned(&e) => {
                            return unsupported(
                                "field(filter()) of a Date FlowFilter whose filter form is not pinned (docs/probes-needed.md)",
                            );
                        }
                        (
                            RtType::Integer
                            | RtType::Decimal
                            | RtType::Date
                            | RtType::Code(_)
                            | RtType::Text(_)
                            | RtType::Option(_)
                            | RtType::Enum(_),
                            Some(e),
                        ) => {
                            if !same_kind(&pf.ty, sty) {
                                return unsupported("a flow filter of another type than the source field");
                            }
                            // Whether it takes over from another condition on the same source field, as a normal field's
                            // filter text does, is not pinned.
                            if calc.conds.iter().filter(|o| o.field == c.field).count() > 1 {
                                return unsupported(
                                    "field(filter()) of a FlowFilter beside another condition on the same field (not pinned)",
                                );
                            }
                            parts.push((c.field, e, false));
                        }
                        (other, Some(_)) => {
                            return unsupported(format!(
                                "field(filter()) of a FlowFilter of type {} (not pinned)",
                                other.describe()
                            ));
                        }
                    }
                }
                ir::CalcValue::FieldFilter(q) => {
                    // `field(filter(F))` over a normal Date field raises, blank or not, saved or not (record/flowfields/
                    // corpus:"REC FfDate Tests"/FieldFilterOverNormalDateField_ReadsTheValue). Other types that are not text are not pinned.
                    if matches!(own[*q].ty, RtType::Date) {
                        let t = self.table(rec)?;
                        return Err(crate::transactions::al_error_code(
                            &format!(
                                "The following field must be a code or text field:\\\\Field: {}\\Type: Date\\Table: {}",
                                self.field_caption(&t, *q),
                                self.caption(&t)
                            ),
                            "DB:ValueIsFilterNotStr",
                        ));
                    }
                    let v = rec.borrow().fields[*q].clone();
                    let Some(text) = text_of(&v) else {
                        return unsupported("field(filter()) of a field that is not text");
                    };
                    // corpus:"CFF Tests"/Record_CalcFields_FieldFilter_ReadsTheParentFieldValueAsAFilterExpression, corpus:"CFF Tests"/Record_CalcFields_FieldFilter_OnASourceFieldAlreadyLinked_ReplacesTheLink: the value is
                    // read as a filter expression, blank imposes nothing, and a filter takes over
                    // from a link on the same source field.
                    if !text.trim().is_empty() {
                        let expr = match sty {
                            // A Text field over a Date source field: the earlier reading, then the pinned forms it refused
                            // (`calc_text_date_filter`). A Code field keeps the earlier reading only.
                            RtType::Date if matches!(own[*q].ty, RtType::Text(_)) => match parse(&text, sty) {
                                Ok(e) => e,
                                Err(refusal) => self.calc_text_date_filter(&text, &enums, refusal)?,
                            },
                            _ => parse(&text, sty)?,
                        };
                        parts.push((c.field, expr, true));
                    }
                }
            }
        }
        let overridden: Vec<usize> = parts.iter().filter(|p| p.2).map(|p| p.0).collect();
        Ok(parts
            .into_iter()
            .filter(|(field, _, is_override)| *is_override || !overridden.contains(field))
            .map(|(field, expr, _)| FieldFilter {
                equal_ends: None,
                lang: al_builtins::filter::filter_language(),
                field,
                expr,
                group: 0,
            })
            .collect())
    }

    /// Calls `f` on every row of `t` passing `filters`, in primary key order.
    pub(crate) fn each_row(
        &mut self,
        cx: &al_data::AccessContext,
        t: &TableDef,
        filters: &[FieldFilter],
        f: impl FnMut(&[Value]) -> Result<(), Signal>,
    ) -> Result<(), Signal> {
        self.each_row_of(None, cx, t, filters, f)
    }

    /// `each_row` over the rows `rec` reads: a temporary record has a table of its own (`store_for`), so its sums
    /// are over those rows and not over the permanent table of the same number.
    pub(crate) fn each_row_of(
        &mut self,
        rec: Option<&Rec>,
        cx: &al_data::AccessContext,
        t: &TableDef,
        filters: &[FieldFilter],
        mut f: impl FnMut(&[Value]) -> Result<(), Signal>,
    ) -> Result<(), Signal> {
        let mut after: Option<Vec<Value>> = None;
        loop {
            let store = match rec {
                Some(r) => self.store_for(r)?,
                None => &mut self.store,
            };
            let next = store
                .next(
                    cx,
                    t,
                    &Scan {
                        key: 0,
                        filters,
                        ascending: true,
                        after: after.as_deref(),
                    },
                )
                .map_err(|e| Signal::unsupported(format!("store error {e}")))?;
            let Some(row) = next else { return Ok(()) };
            f(&row)?;
            after = Some(position(t, 0, &row));
        }
    }

    /// `CalcSums`: the sum of stored number fields over the record's own
    /// filters (corpus:"Test Record FlowField"/Record_CalcFields_NoChildren_CountIsZero, corpus:"Test Record FlowField"/Record_CalcSums_SingleDecimalField_ReturnsTotalSum, corpus:"Test Record FlowField"/Record_CalcSums_WithFilter_SumsOnlyMatching).
    ///
    /// A Duration field sums too, also one in no SumIndexFields (corpus:"LT AD CalcSums Duration"
    /// CalcSums_Duration_All, _Filtered, _NotInSumIndexFields; `FieldRef.CalcSum`: FieldRefCalcSumTypes).
    pub(crate) fn calc_sums(&mut self, rec: &Rec, positions: &[usize]) -> Result<(), Signal> {
        self.relation_field_no_calc_sum(rec, positions)?;
        let engine = self.engine.clone();
        let table = rec.borrow().table as usize;
        let t = self.engine.tables[table].clone().expect("table");
        let fields = &engine.program.objects[table].table.as_ref().expect("table").fields;
        for &p in positions {
            let f = &fields[p];
            if !f.stored
                || !matches!(f.ty, RtType::Decimal | RtType::Integer | RtType::BigInteger) && f.ty != RtType::Duration
            {
                return unsupported(format!(
                    "CalcSums on {} (only stored number fields are implemented)",
                    f.name
                ));
            }
        }
        let (filters, flow_field_filters) = self.split_filters(rec)?;
        let mut sums = vec![Decimal::ZERO; positions.len()];
        let cx = self.cx_for(rec, &t)?;
        // A database Field table's CalcSums of RelationFieldNo is refused above (`relation_field_no_calc_sum`).
        let stored = self.assumed_value_stored_rows(rec);
        let mut add = |row: &[Value]| -> Result<(), Signal> {
            for (s, &p) in sums.iter_mut().zip(positions) {
                al_builtins::placeholder_output::size_read(&row[p], "CalcSums of a record field holding the value")?;
                stored.read(&t, row, p);
                *s += number(&row[p]).ok_or_else(|| non_number(&row[p]))?;
            }
            Ok(())
        };
        if flow_field_filters.is_empty() {
            self.each_row_of(Some(rec), &cx, &t, &filters, &mut add)?;
        } else {
            // The sum is over the rows whose FlowField value passes the filter (corpus:"LT CSFF CalcSums":
            // CalcSums_FilterFlowFieldNotZero_Result, CalcSums_FlowFieldRangeAndStoredFilter_Result, CalcSums_SetRangeFlowFieldZero_Result).
            let mut rows = Vec::new();
            self.each_row_of(Some(rec), &cx, &t, &filters, |row| {
                rows.push(row.to_vec());
                Ok(())
            })?;
            for row in rows {
                if self.passes_flow_field_filters(rec, &row, &flow_field_filters)? {
                    add(&row)?;
                }
            }
        }
        // The sums land in the record's fields only once all are known; a page background task's repeated CalcSums answers its
        // first answer (query_cache.rs).
        let mut fresh = Vec::new();
        for (s, &p) in sums.into_iter().zip(positions) {
            fresh.push(to_number(s, &fields[p].ty, false)?);
        }
        let out = self.cached_calc_sums(rec, &cx, &t, positions, fresh)?;
        let mut r = rec.borrow_mut();
        for (&p, v) in positions.iter().zip(out) {
            crate::platform::assumed_value::al_write(&mut r.fields, p, v);
        }
        Ok(())
    }

    /// Splits a record's filters into those the store can evaluate (stored
    /// fields) and those on FlowFields. Filters on FlowFilter fields are
    /// dropped: they hold no data and never constrain their own table (corpus
    /// corpus:"CFF Tests"/Record_FindFirst_FlowFilterSet_DoesNotConstrainTheRecordItself).
    pub(crate) fn split_filters(&self, rec: &Rec) -> Result<(Vec<FieldFilter>, Vec<FieldFilter>), Signal> {
        let statement = self.decimal_statement(rec);
        let r = rec.borrow();
        al_builtins::xport_view::rows_read(&r);
        let fields = &self.engine.program.objects[r.table as usize]
            .table
            .as_ref()
            .expect("table")
            .fields;
        let (mut stored, mut flow_fields) = (Vec::new(), Vec::new());
        for f in &r.filters {
            let schema = &fields[f.field];
            if schema.stored {
                stored.push(f.clone());
            } else if !schema.flow_filter {
                flow_fields.push(f.clone());
            }
        }
        // A database table compares its Time and DateTime columns with the filter values rounded as the columns hold them
        // (corpus:"LT P130 Date Filters"/BT_DateTimeFilter_999Milliseconds, corpus:"LT P130 Date Filters"/StoreDates).
        if !r.temporary {
            if let (Some(t), Some(schema)) = (
                self.engine.tables[r.table as usize].as_ref(),
                self.engine.program.objects[r.table as usize].table.as_ref(),
            ) {
                crate::sqltime::round_filters(t, schema, &mut stored);
                crate::decimal_column::read_filters(t, schema, &mut stored, statement)?;
            }
        }
        Ok((stored, flow_fields))
    }

    /// Whether a row passes the filters set on FlowFields: each is checked
    /// against the field's calculated value for that row (corpus
    /// record/TestRecordFlowFieldFilterVisitor.al:30,49).
    pub(crate) fn passes_flow_field_filters(
        &mut self,
        rec: &Rec,
        row: &[Value],
        filters: &[FieldFilter],
    ) -> Result<bool, Signal> {
        let table = rec.borrow().table as usize;
        let def = self.engine.tables[table].clone().expect("table");
        // `@` alone on a FlowField as BC reads the rows for the Record call that is running (al-data
        // `MemStore::at_sign_alone_read`): Count and IsEmpty read the database (BgTaskQueryCache.al:5809, AtSignAloneReads.al:366,
        // :730); Find, FindFirst, FindLast, FindSet and Next check each row (AtSignAloneReads.al:366, :730). Any other reader keeps
        // the filters: a Code field refuses.
        let call = |m: RecordOp| self.is_al_record_call(m, rec);
        let row_check = if call(RecordOp::Count) || call(RecordOp::IsEmpty) {
            Some(false)
        } else {
            [
                RecordOp::Find,
                RecordOp::FindFirst,
                RecordOp::FindLast,
                RecordOp::FindSet,
                RecordOp::Next,
            ]
            .into_iter()
            .any(call)
            .then_some(true)
        };
        let filters = match row_check {
            Some(row_check) => self.store_for(rec)?.at_sign_alone_read(&def, filters, row_check),
            None => std::borrow::Cow::Borrowed(filters),
        };
        let probe = {
            let r = rec.borrow();
            let mut p = r.clone();
            p.fields = row.to_vec().into();
            p.temporary = false;
            p.auto_calc.clear();
            Rc::new(RefCell::new(p))
        };
        let asked = self.temporary_filter_asked(rec);
        for f in filters.iter() {
            self.check_calc_field(table, f.field)?;
            let v = self.calc_value_in(&probe, f.field, &mut Vec::new(), asked)?;
            if !f.expr.matches(&v)? {
                return Ok(false);
            }
        }
        Ok(true)
    }

    /// `CalcFields`, `CalcSums` and `SetAutoCalcFields`; `asked` is the caller a `CalcFields` calculates for.
    pub(crate) fn flow_op_asked(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        args: &[Value],
        asked: Asked,
    ) -> Result<Value, Signal> {
        let positions: Vec<usize> = args
            .iter()
            .map(|a| match a {
                Value::Integer(p) => Ok(*p as usize),
                other => unsupported(format!("field argument {}", other.describe())),
            })
            .collect::<Result<_, _>>()?;
        match method {
            RecordOp::CalcFields => {
                self.calc_fields_asked(rec, &positions, asked)?;
                crate::partial::note_buffer_write(&mut rec.borrow_mut());
            }
            RecordOp::CalcSums => {
                self.calc_sums(rec, &positions)?;
                crate::partial::note_buffer_write(&mut rec.borrow_mut());
            }
            RecordOp::SetAutoCalcFields => {
                let table = rec.borrow().table as usize;
                for &p in &positions {
                    // A Blob is accepted and loaded by every read (corpus
                    // corpus:"LT PnA Blob Length"/Length_InMemoryAndFindVariants:
                    // `findfirst-autocalc` 5 against `findfirst-unloaded` 11).
                    if self.is_blob_field(table, p) {
                        continue;
                    }
                    self.check_calc_field(table, p)?;
                }
                // A call adds its fields to the set, and a call without fields empties it
                // (corpus:"LT RcB FlowFields"/SetAutoCalcFields_Reset_And_Replace `replaced`, `cleared`).
                let mut r = rec.borrow_mut();
                if positions.is_empty() {
                    r.auto_calc.clear();
                    // The record now calculates nothing of its own accord: its reads no longer rest on what its caller's
                    // set was (`RecordState::auto_calc_dropped`).
                    r.auto_calc_dropped = false;
                } else {
                    for p in positions {
                        if !r.auto_calc.contains(&p) {
                            r.auto_calc.push(p);
                        }
                    }
                }
            }
            other => return unsupported(format!("Record.{other}")),
        }
        Ok(Value::Boolean(true))
    }

    /// After a row is read into `rec`: the fields of `SetAutoCalcFields`. A row read of a by-value copy that did not take its
    /// caller's SetAutoCalcFields (`RecordState::auto_calc_dropped`) rests on `by-value-record-no-auto-calc`, also when the
    /// copy set fields of its own (record/filters/ByValueAutoCalcFields.al `ByValueAutoCalc_Codeunit_CalleeAddsAutoCalc`:
    /// only those are calculated).
    pub(crate) fn auto_calculate(&mut self, rec: &Rec) -> Result<(), Signal> {
        let (auto, dropped) = {
            let r = rec.borrow();
            (r.auto_calc.clone(), r.auto_calc_dropped)
        };
        if dropped {
            al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::ByValueRecordNoAutoCalc);
        }
        if auto.is_empty() {
            return Ok(());
        }
        // A temporary record loads an auto-calculated Blob like a stored row (corpus:"LT TB Temporary Blob":
        // Temporary_SetAutoCalcFields_ThenFind).
        self.permission_autocalc = true;
        let r = self.calc_fields(rec, &auto);
        self.permission_autocalc = false;
        r
    }
}

/// Why a Sum cannot add a value: a column a platform row leaves unknown, or not a number.
fn non_number(v: &Value) -> Signal {
    Signal::unsupported(
        v.unknown()
            .map_or_else(|| "sum over a non-number".to_string(), str::to_string),
    )
}

/// A filter on a Date FlowFilter whose reading through `field(filter())` is pinned (record/flowfields/
/// corpus:"REC FfDate Tests"): one date, a range, `>`, `<`, `<>`, and a list of dates and ranges.
fn date_flow_filter_pinned(e: &FilterExpr) -> bool {
    match e {
        FilterExpr::Eq(_) | FilterExpr::RangeSame(_) | FilterExpr::Range(..) => true,
        FilterExpr::Ne(_) | FilterExpr::Lt(_) | FilterExpr::Gt(_) => true,
        FilterExpr::Or(parts) => parts
            .iter()
            .all(|p| matches!(p, FilterExpr::Eq(_) | FilterExpr::RangeSame(_) | FilterExpr::Range(..))),
        _ => false,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use al_data::FieldDef;

    fn table(keys: Vec<usize>, types: &[RtType]) -> TableDef {
        TableDef {
            object: 0,
            name: "T".into(),
            fields: types
                .iter()
                .enumerate()
                .map(|(i, ty)| FieldDef {
                    id: i as u32 + 1,
                    name: format!("F{i}"),
                    ty: ty.clone(),
                    stored: true,
                    code_storage: Default::default(),
                })
                .collect(),
            keys: vec![keys],
            per_company: false,
        }
    }

    fn eq(field: usize, v: i32) -> FieldFilter {
        FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field,
            expr: FilterExpr::Eq(Value::Integer(v)),
            group: 0,
        }
    }

    fn range(field: usize) -> FieldFilter {
        FieldFilter {
            equal_ends: None,
            lang: al_builtins::filter::filter_language(),
            field,
            expr: FilterExpr::Range(Some(Value::Integer(1)), None),
            group: 0,
        }
    }

    #[test]
    fn rows_come_in_the_order_of_the_first_key_field() {
        let t = table(vec![0, 1], &[RtType::Integer, RtType::Date]);
        assert!(key_ordered_by(&t, &[], 0));
        assert!(key_ordered_by(&t, &[range(0)], 0));
    }

    #[test]
    fn a_later_key_field_orders_the_rows_only_when_the_earlier_ones_are_pinned() {
        // Date's key: (Period Type, Period Start). Corpus record/TestDateVirtualTableFlowField.al:140.
        let t = table(vec![0, 1], &[RtType::Integer, RtType::Date]);
        assert!(!key_ordered_by(&t, &[], 1));
        assert!(!key_ordered_by(&t, &[range(0)], 1));
        assert!(key_ordered_by(&t, &[eq(0, 0)], 1));
        // Two filters on the pinned field are not one pin.
        assert!(!key_ordered_by(&t, &[eq(0, 0), range(0)], 1));
        // A filter on the ordered field itself does not matter.
        assert!(key_ordered_by(&t, &[eq(0, 0), range(1)], 1));
    }

    #[test]
    fn only_numbers_and_dates_sort_the_same_as_the_comparison_a_formula_uses() {
        let t = table(vec![0], &[RtType::Code(Some(20)), RtType::Integer]);
        assert!(!key_ordered_by(&t, &[], 0));
        // A field outside the primary key says nothing about the order.
        let t = table(vec![0], &[RtType::Integer, RtType::Integer]);
        assert!(!key_ordered_by(&t, &[], 1));
    }
}
