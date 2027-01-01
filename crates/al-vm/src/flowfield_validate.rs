//! The write side of `Validate` on a FlowField: the errors for a FlowField that is no Decimal sum, and
//! the source row a Decimal Sum FlowField inserts.
//!
//! Entry points: `validate_flowfield` (before OnValidate), `finish_flowfield_validate` (after it).
//! The read side is `flowfields.rs`.
//!
//! A shape BC was not measured on is refused. A pass through a shape measured only by the open corpus
//! pull requests 2715 and 2687 is marked [`Assumption::FlowfieldSumValidateRules`].

use crate::Session;
use crate::transactions::al_error_code;
use crate::translations::CaptionReader;
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::describe::Describe;
use al_builtins::filter::{FilterExpr, bound_order, quoted_content_marked};
use al_builtins::native::{AlError, Signal, unsupported};
use al_builtins::ops;
use al_builtins::record_op::RecordOp;
use al_builtins::value::{RecordState, RtType, Value};
use al_data::{Scan, Store, TableDef};
use al_ir as ir;
use std::cell::RefCell;
use std::cmp::Ordering;
use std::rc::Rc;

type Rec = Rc<RefCell<RecordState>>;

/// What a condition of a formula gives the new source row.
struct Sets {
    /// (source field position, value), in field number order.
    values: Vec<(usize, Value)>,
    /// A condition that is no `field()`.
    fixed: bool,
}

/// The value of a filter on the new source row (corpus PR 2715).
enum Permitted {
    Value(Value),
    /// The lowest interval of the permitted values has no inclusive bound: BC raises.
    Error,
    Unmeasured,
}

impl Permitted {
    /// The same answer for the new row.
    fn same_as(&self, other: &Permitted) -> bool {
        match (self, other) {
            (Permitted::Value(a), Permitted::Value(b)) => code_point_order(a, b) == Some(Ordering::Equal),
            (Permitted::Error, Permitted::Error) | (Permitted::Unmeasured, Permitted::Unmeasured) => true,
            _ => false,
        }
    }
}

impl Session {
    /// `Validate` on the FlowField at `pos` (corpus:"LT DI FW Write Tests"). A Count, Exist or Lookup FlowField
    /// that is no Decimal, and a Sum FlowField of a whole number or a Duration, raise FlowFieldValidation (corpus:"LT DI FW Write Tests"/DI_ValidateFlowField, corpus:"LT DI FW Write Tests"/DI_FieldRefWrite, corpus:"LT DI FW Write Tests"/DI_ExistAndLookupAssigned) after its OnValidate ran with the
    /// new value: the error comes back as `Some` for the caller to raise then (corpus:"FFM Ops Tests"/FlowFieldValidate_ValueAndTrigger_Group2 CntF,
    /// `CntF.log` is `CntF=7;`; ExF and LkF alike). A Decimal Sum FlowField inserts the difference between `value` and the
    /// current sum into the source table, then holds `value` (corpus:"LT DI FW Write Tests"/DI_ValidateSumFlowFieldSourceRow, corpus:"LT DI FW Write Tests"/DI_ValidateFlowField), a negated sum with the sign
    /// turned (corpus:"FFM Ops Tests"/FlowFieldValidate_ValueAndTrigger_Group1). A Decimal FlowField with another formula raises the "must start with 'Sum(...'"
    /// error. Every other shape is refused: it is not pinned.
    pub(crate) fn validate_flowfield(&mut self, rec: &Rec, t: &TableDef, pos: usize) -> Result<Option<Signal>, Signal> {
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
        if calc
            .conds
            .iter()
            .any(|c| matches!(c.value, ir::CalcValue::UpperLimitOfFilter(_)))
        {
            return unsupported("Validate on a FlowField with field(upperlimit(filter())) in its formula (not pinned)");
        }
        use ir::CalcMethod as M;
        let decimal_sum = calc.method == M::Sum && f.ty == RtType::Decimal;
        // On a record with a lookup FlowField key the mark stays on while Validate runs (`write_on_lookup_key`, which
        // records the assumption). There a DateTime lookup raises the typed error too, and a Decimal lookup's error has
        // the same code (assumption `flowfield-lookup-key-order`).
        let on_lookup_key = rec.borrow().unpinned_buffer == Some(crate::records::FLOWFIELD_KEY);
        let typed_error = matches!(
            (calc.method, &f.ty),
            (M::Count, RtType::Integer) | (M::Exist, RtType::Boolean) | (M::Lookup, RtType::Text(_) | RtType::Code(_))
        ) || (on_lookup_key && calc.method == M::Lookup && f.ty == RtType::DateTime);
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
                code: if on_lookup_key && calc.method == M::Lookup {
                    "FlowFieldValidation".into()
                } else {
                    al_builtins::native::UNPINNED_ERROR.into()
                },
                call_stack: String::new(),
                ..Default::default()
            })));
        }
        // A sum into a whole number or a Duration raises the same error (corpus PR 2687). Whether its OnValidate runs first
        // was not measured.
        let whole_sum = calc.method == M::Sum
            && matches!(f.ty, RtType::Integer | RtType::BigInteger | RtType::Duration)
            && !self.validate_is_hooked(t, f)?;
        if whole_sum {
            assume(Assumption::FlowfieldSumValidateRules);
        }
        if !decimal_sum && !typed_error && !whole_sum {
            return unsupported(format!(
                "Validate on the FlowField {} of type {} with this CalcFormula method (not pinned)",
                f.name,
                f.ty.describe()
            ));
        }
        if typed_error || whole_sum {
            // The text names the field and the table; whether by name or caption is not pinned where they differ.
            let (field, caption) = (f.name.clone(), self.field_caption(t, pos));
            let table_caption = self.caption(t);
            if field != caption || t.name != table_caption {
                return unsupported("the FlowFieldValidation error of a field or table with a caption (not pinned)");
            }
            return Ok(Some(al_error_code(
                &format!(
                    "The type of the {field} FlowField in the {} table must be Decimal.",
                    t.name
                ),
                "FlowFieldValidation",
            )));
        }
        if rec.borrow().company.is_some() {
            return refuse(f, "another company");
        }
        if f.relation {
            return refuse(f, "a FlowField with a relation");
        }
        Ok(None)
    }

    /// The end of a Validate on a FlowField, after its OnValidate ran: raises `error`, the one [`Session::validate_flowfield`]
    /// held back, with the variable holding the value from before the call again (corpus:"FFM Ops Tests"/FlowFieldValidate_ValueAndTrigger_Group2 `CntF.value` is 4 after
    /// Validate with 7; corpus:"LT DI FW Write Tests"/QB_ValidateOneArgFlowFieldWithOnValidate, corpus:"LT DI FW Write Tests"/QB_ValidateOneArgFlowFieldWithOnValidate#'count value' `count value` 0 for a field that was not calculated); else writes the
    /// difference of a Decimal Sum FlowField.
    /// An error of that difference leaves the old value too (corpus PR 2715).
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
        // The one-argument Validate takes the value the variable holds: 0 without CalcFields, the sum after it, or an assigned
        // value (DiFwWriteTests.al:860-926, QB_ValidateOneArgFlowFieldWithOnValidate).
        let target = ops::convert(value.unwrap_or_else(|| old_value.clone()), &t.fields[pos].ty)?;
        if ops::compare(&rec.borrow().fields[pos], &target).ok() != Some(Ordering::Equal) {
            return unsupported("an OnValidate that changes the value of the Sum FlowField it validates (not pinned)");
        }
        let written = self.write_sum_difference(rec, t, pos, target);
        if matches!(written, Err(Signal::Error(_))) {
            assume(Assumption::FlowfieldSumValidateRules);
            rec.borrow_mut().fields[pos] = old_value;
        }
        written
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

    /// After the OnValidate of a Decimal Sum FlowField: inserts the difference between `target` and the current sum into the
    /// source table, with Insert(true): the source table's OnInsert runs after the FlowField's OnValidate
    /// (corpus:"LT CF Page Leads"/EditableFlowField_SetValue, `Amount.OnValidate:50/30,Entry.OnInsert`).
    ///
    /// The order is BC's (corpus PR 2715 and 2687): the difference; no row and no further check when it is 0; the condition
    /// values and their filter error; the key of the source table; the row.
    fn write_sum_difference(&mut self, rec: &Rec, t: &TableDef, pos: usize, target: Value) -> Result<(), Signal> {
        let engine = self.engine.clone();
        let table = t.object as usize;
        let f = &engine.program.objects[table].table.as_ref().expect("table").fields[pos];
        let calc = f.calc.as_ref().expect("checked by validate_flowfield");
        let src_t = self.engine.tables[calc.table].clone().expect("table");
        let temporary = rec.borrow().temporary;
        let key_field = match src_t.keys[0].as_slice() {
            [k] if src_t.fields[*k].ty == RtType::Integer => Some(*k),
            _ => None,
        };
        // Shapes corpus PR 2715 and 2687 alone measured; the pins below read none of them.
        if !self.plain_conditions(rec, t, pos)? || temporary || key_field.is_none() {
            assume(Assumption::FlowfieldSumValidateRules);
        }
        let current = {
            self.check_calc_field(table, pos)?;
            self.calc_value(rec, pos)?
        };
        let (Value::Decimal(cur), Value::Decimal(new)) = (&current, &target) else {
            return refuse(f, "a sum that is not a Decimal");
        };
        // A negated sum holds the value too: the new row takes the difference with the sign turned, so `-sum` is the value
        // afterwards (corpus:"FFM Ops Tests"/FlowFieldValidate_ValueAndTrigger_Group1 NSumF: Validate with 5.5, CalcFields gives 5.5;
        // al-runner issue 7422), also when the value and the sum are both not 0 (corpus:"FFM NSum Tests"/NSum_SumThree_ValidateEight).
        let diff = if calc.negate { *cur - *new } else { *new - *cur };
        // The pins of a negated sum with a sum that is not 0 change it; the unchanged value is corpus PR 2715.
        if calc.negate && diff.is_zero() && !cur.is_zero() {
            assume(Assumption::FlowfieldSumValidateRules);
        }
        // No row when the value is the sum already (corpus:"LT DI FW Write Tests"/DI_ValidateSumFlowFieldSourceRow `p1 same src`).
        if !diff.is_zero() {
            let Some(at) = calc.field else {
                return refuse(f, "a sum without a field");
            };
            let sets = self.condition_values(rec, t, pos)?;
            let Some(key) = key_field else {
                return Err(self.source_key_error(&src_t)?);
            };
            let row = self.new_source_row(&src_t, key, temporary)?;
            let fields = &engine.program.objects[calc.table].table.as_ref().expect("table").fields;
            let validated = || sets.values.iter().map(|(p, _)| *p).chain([at]);
            // A row main built differently: an InitValue, or code and relations on a field it assigned.
            let mut departs = sets.fixed || fields.iter().any(|f| f.init.is_some());
            for p in validated() {
                departs |= fields[p].relation || self.validate_is_hooked(&src_t, &fields[p])?;
            }
            if departs {
                assume(Assumption::FlowfieldSumValidateRules);
            }
            let diff = ops::convert(Value::Decimal(diff), &src_t.fields[at].ty)?;
            for (p, v) in sets.values.into_iter().chain([(at, diff)]) {
                self.record_op(RecordOp::Validate, &row, &mut [Value::Integer(p as i32), v])?;
            }
            self.record_op(RecordOp::Insert, &row, &mut [Value::Boolean(true)])?;
        }
        rec.borrow_mut().fields[pos] = target;
        Ok(())
    }

    /// Refuses a FlowFilter that a condition reads with filters in two filter groups: CalcFields reads one of them, so the
    /// sum is wrong (al-runner issue 12242). Returns whether every condition is one the pins cover: a `field()` of a stored
    /// field, or of a FlowFilter with no filter, one value or a closed range.
    fn plain_conditions(&mut self, rec: &Rec, t: &TableDef, pos: usize) -> Result<bool, Signal> {
        let engine = self.engine.clone();
        let schema = engine.program.objects[t.object as usize].table.as_ref().expect("table");
        let f = &schema.fields[pos];
        let calc = f.calc.as_ref().expect("checked by validate_flowfield");
        let two_groups = |q: usize| rec.borrow().filters.iter().filter(|x| x.field == q).count() > 1;
        let mut plain = true;
        for c in &calc.conds {
            let (q, is_field) = match c.value {
                ir::CalcValue::Field(q) => (q, true),
                ir::CalcValue::UpperLimit(q) | ir::CalcValue::UpperLimitOfFilter(q) | ir::CalcValue::FieldFilter(q) => {
                    (q, false)
                }
                ir::CalcValue::Const(_) | ir::CalcValue::Filter(_) | ir::CalcValue::QuotedFilter(_) => {
                    plain = false;
                    continue;
                }
            };
            let other = &schema.fields[q];
            let flow_field = !other.flow_filter && !other.stored;
            // A parent FlowField may read any FlowFilter of the record.
            if (other.flow_filter && two_groups(q))
                || (flow_field && (0..schema.fields.len()).any(|p| schema.fields[p].flow_filter && two_groups(p)))
            {
                return refuse(f, "a FlowFilter with filters in two filter groups");
            }
            let one_range = rec
                .borrow()
                .filters
                .iter()
                .find(|x| x.field == q)
                .is_none_or(|x| matches!(x.expr, FilterExpr::Eq(_) | FilterExpr::Range(Some(_), Some(_))));
            // Only a Date upperlimit() was measured with another filter; this runs before the sum raises its error.
            if matches!(c.value, ir::CalcValue::UpperLimit(_)) && !one_range && other.ty != RtType::Date {
                return refuse(f, "a field(upperlimit()) of a filter that is not one value or a range");
            }
            plain &= is_field && !flow_field && (!other.flow_filter || one_range);
        }
        Ok(plain)
    }

    /// The values the where-conditions of the Sum FlowField at `pos` give the new source row: a `field()` its value (a parent
    /// FlowField calculated first), a `const()` the constant, a `field(upperlimit())` the upper bound, a `filter()`, a
    /// `field(filter())` and a FlowFilter the lower end of what it permits, or BC's error
    /// (corpus:"LT DI FW Write Tests"/DI_ValidateSumFlowFieldSourceRow; corpus PR 2715 and 2687).
    /// [`Session::plain_conditions`] has refused two filter groups.
    fn condition_values(&mut self, rec: &Rec, t: &TableDef, pos: usize) -> Result<Sets, Signal> {
        let engine = self.engine.clone();
        let schema = engine.program.objects[t.object as usize].table.as_ref().expect("table");
        let f = &schema.fields[pos];
        let calc = f.calc.as_ref().expect("checked by validate_flowfield");
        let src = &engine.program.objects[calc.table].table.as_ref().expect("table").fields;
        let is_field = |c: &ir::CalcCond| matches!(c.value, ir::CalcValue::Field(_));
        let twice = |c: &ir::CalcCond| calc.conds.iter().filter(|d| d.field == c.field).count() > 1;
        if calc.conds.iter().any(|c| !is_field(c) && twice(c)) {
            return refuse(f, "two conditions on one field");
        }
        // `const()`, `filter()` and `field(filter())` are read as CalcFields reads them.
        let filters = match calc.conds.iter().all(is_field) {
            true => Vec::new(),
            false => self.calc_filters(rec, calc, &mut Vec::new())?,
        };
        let mut sets = Sets {
            values: Vec::new(),
            fixed: !calc.conds.iter().all(is_field),
        };
        let mut errors = Vec::new();
        for c in &calc.conds {
            let sty = &src[c.field].ty;
            let code = |t: &RtType| matches!(t, RtType::Code(_));
            let parsed = || filters.iter().find(|x| x.field == c.field).map(|x| x.expr.clone());
            let flow_filter = |q: usize| {
                rec.borrow()
                    .filters
                    .iter()
                    .find(|x| x.field == q)
                    .map(|x| x.expr.clone())
            };
            let (expr, from_flow_filter) = match &c.value {
                ir::CalcValue::Const(_) => match parsed() {
                    Some(FilterExpr::Eq(v))
                        if matches!(sty, RtType::Boolean | RtType::Integer | RtType::Option(_)) || code(sty) =>
                    {
                        sets.values.push((c.field, v));
                        continue;
                    }
                    _ => return refuse(f, "a const() condition on a field of a type that is not measured"),
                },
                ir::CalcValue::Filter(_) | ir::CalcValue::QuotedFilter(_) => match parsed() {
                    Some(e) => (e, false),
                    None => return refuse(f, "a filter() condition that keeps every row"),
                },
                // A blank text filters nothing and gives nothing.
                ir::CalcValue::FieldFilter(q)
                    if !schema.fields[*q].flow_filter && code(&schema.fields[*q].ty) && code(sty) =>
                {
                    match parsed() {
                        Some(e) => (e, false),
                        None => continue,
                    }
                }
                ir::CalcValue::UpperLimit(q) if *sty == RtType::Date => match flow_filter(*q) {
                    None => continue,
                    // `..D` and `<=D` as well (corpus PR 2715, codeunit SVO Upper). A filter with no upper bound raised
                    // when the sum was read.
                    Some(FilterExpr::Eq(v) | FilterExpr::Le(v) | FilterExpr::Range(_, Some(v))) => {
                        sets.values.push((c.field, ops::convert(v, sty)?));
                        continue;
                    }
                    Some(_) => return refuse(f, "a field(upperlimit()) of a filter with no measured upper bound"),
                },
                ir::CalcValue::UpperLimit(_) | ir::CalcValue::UpperLimitOfFilter(_) | ir::CalcValue::FieldFilter(_) => {
                    return refuse(
                        f,
                        "a field(upperlimit()) or field(filter()) condition of a type that is not measured",
                    );
                }
                ir::CalcValue::Field(q) if schema.fields[*q].flow_filter => match flow_filter(*q) {
                    None => continue,
                    Some(e) => (e, true),
                },
                ir::CalcValue::Field(q) => {
                    let parent = &schema.fields[*q];
                    let v = if parent.stored {
                        rec.borrow().fields[*q].clone()
                    } else if code(&parent.ty) && code(sty) {
                        self.check_calc_field(t.object as usize, *q)?;
                        self.calc_value(rec, *q)?
                    } else {
                        return refuse(f, "a where-condition on a FlowField that is no Code");
                    };
                    sets.values.push((c.field, ops::convert(v, sty)?));
                    continue;
                }
            };
            let code_or_integer = code(sty) || *sty == RtType::Integer;
            // One value or a closed range: any type through a FlowFilter (main's answer), also Date through filter().
            let permitted = match &expr {
                FilterExpr::Eq(v) | FilterExpr::Range(Some(v), Some(_))
                    if from_flow_filter || code_or_integer || *sty == RtType::Date =>
                {
                    Permitted::Value(v.clone())
                }
                _ => match &c.value {
                    ir::CalcValue::QuotedFilter(text) => self.permitted_by_quoted(sty, text, &expr),
                    _ if code_or_integer => permitted(&expr, true),
                    _ => Permitted::Unmeasured,
                },
            };
            match permitted {
                Permitted::Value(v) => sets.values.push((c.field, ops::convert(v, sty)?)),
                Permitted::Error => errors.push(expr),
                Permitted::Unmeasured => return refuse(f, "a filter whose value for the new row is not measured"),
            }
        }
        match errors.as_slice() {
            [] => {
                sets.values.sort_by_key(|(p, _)| src[*p].id);
                Ok(sets)
            }
            [e] => Err(al_error_code(
                &format!(
                    "Cannot validate FlowField. The expression '{}' must be a single value or an inclusive range of \
                     permitted values such as A..Z.",
                    self.filter_text(e)?
                ),
                "DB:Ok",
            )),
            _ => refuse(f, "two conditions that each raise"),
        }
    }

    /// What `filter('text')`, read as `e`, gives a source field of type `ty`: [`permitted`], and the shapes measured only for a
    /// quoted literal (corpus-pr3151:"QCF Quoted Filter Tests"). A Text source and these shapes refused before that probe.
    fn permitted_by_quoted(&self, ty: &RtType, text: &str, e: &FilterExpr) -> Permitted {
        let on_text = matches!(ty, RtType::Text(_));
        let code_or_integer = matches!(ty, RtType::Code(_) | RtType::Integer);
        // corpus-pr3191:"QCG Quoted Filter Tests"/EmptyContentValidateWrites: `filter('')` on an Option with a blank member.
        let blank_option = text.is_empty() && matches!(ty, RtType::Option(_));
        if !on_text && !code_or_integer && !blank_option {
            return Permitted::Unmeasured;
        }
        // A marked content did not run before the reader, so it has no code point answer to keep.
        let marked = quoted_content_marked(text);
        let found = match permitted(e, code_or_integer && !marked) {
            Permitted::Unmeasured => permitted_quoted_only(e, on_text),
            known => known,
        };
        // A shape code points do not answer was refused before: it has the language limit of the probe.
        let new_shape = matches!(permitted_in(e, &code_point_order), Permitted::Unmeasured);
        if code_or_integer && !new_shape && !marked {
            return found;
        }
        // BC translates the error: only the English text is served.
        let served = match found {
            Permitted::Value(_) => self.quoted_filter_language(),
            Permitted::Error => self.global_language() == 1033,
            Permitted::Unmeasured => false,
        };
        if !served {
            return Permitted::Unmeasured;
        }
        assume(Assumption::CalcFormulaQuotedFilterText);
        found
    }

    /// The error for a source table whose primary key is not one Integer field (corpus PR 2715 and 2687), or the refusal
    /// for a key type neither measured.
    fn source_key_error(&mut self, src_t: &TableDef) -> Result<Signal, Signal> {
        let measured = match src_t.keys[0].as_slice() {
            [k] => matches!(
                src_t.fields[*k].ty,
                RtType::Code(_)
                    | RtType::Text(_)
                    | RtType::Guid
                    | RtType::Option(_)
                    | RtType::BigInteger
                    | RtType::Decimal
                    | RtType::Boolean
                    | RtType::Date
                    | RtType::DateTime
                    | RtType::Time
            ),
            key => !key.is_empty(),
        };
        if !measured {
            return unsupported("Validate on a Sum FlowField over a source table with a key of this type (not pinned)");
        }
        let caption = self.caption_checked(src_t, CaptionReader::Other)?;
        Ok(al_error_code(
            &format!(
                "The primary key in the {caption} table can contain only one field, and its type must be Integer."
            ),
            "FlowFieldValidation",
        ))
    }

    /// A fresh source record with its InitValues and the next entry number (corpus PR 2715): 1 in an empty table and for a
    /// temporary record, whose row goes into a temporary source record of its own.
    fn new_source_row(&mut self, src_t: &TableDef, key: usize, temporary: bool) -> Result<Rec, Signal> {
        let table = src_t.object;
        let Value::Record(row) = self.default_value(&RtType::Record(table, temporary)) else {
            return unsupported("Validate on a Sum FlowField without a source record");
        };
        let entry = if temporary {
            1
        } else {
            let cx = self.cx_for(&row, src_t)?;
            let scan = Scan {
                key: 0,
                filters: &[],
                ascending: false,
                after: None,
            };
            let last = self
                .store
                .next(&cx, src_t, &scan)
                .map_err(|e| Signal::unsupported(format!("store error {e}")))?;
            match last.map(|r| r[key].clone()) {
                // corpus:"LT DI FW Write Tests"/DI_ValidateSumFlowFieldSourceRow `101` after `100`.
                Some(Value::Integer(n)) => match n.checked_add(1) {
                    Some(next) => next,
                    None => return unsupported("Validate on a Sum FlowField past the last entry number (not pinned)"),
                },
                None => {
                    assume(Assumption::FlowfieldSumValidateRules);
                    1
                }
                _ => return unsupported("Validate on a Sum FlowField over an unreadable key"),
            }
        };
        let initial = self.initial_fields(table as usize);
        let mut r = row.borrow_mut();
        r.fields = initial;
        r.fields[key] = Value::Integer(entry);
        drop(r);
        Ok(row)
    }
}

/// The refusal of a shape of `Validate` on the Sum FlowField `f` that BC was not measured on.
fn refuse<T>(f: &ir::Field, why: &str) -> Result<T, Signal> {
    unsupported(format!("Validate on the Sum FlowField {}: {why} (not pinned)", f.name))
}

/// The value BC gives the new row for a filter: the lower bound of the lowest interval the filter permits, else its
/// upper bound, else an error (corpus PR 2715). Only the measured shapes of an expression answer. The bounds follow the
/// order CalcFields reads them in, collation, not code points
/// (corpus-pr3191:"QCG Quoted Filter Tests"/ValidateTakesTheLowestValueInKeyOrder); an answer that differs from the code
/// point one is flagged. `by_code_points`: a condition on a Code or Integer field that code points answered before (a
/// quoted literal without marked characters, a `filter()`, a FlowFilter); where the key order measures none, that answer
/// stays.
fn permitted(e: &FilterExpr, by_code_points: bool) -> Permitted {
    let found = match permitted_in(e, &bound_order) {
        Permitted::Unmeasured => left_out_below(e),
        found => found,
    };
    if !by_code_points {
        return found;
    }
    let before = permitted_in(e, &code_point_order);
    match found {
        Permitted::Unmeasured => before,
        found => {
            if !found.same_as(&before) {
                assume(Assumption::CalcFormulaQuotedFilterText);
            }
            found
        }
    }
}

fn code_point_order(a: &Value, b: &Value) -> Option<Ordering> {
    ops::compare(a, b).ok()
}

/// `B..C&<>A`, `A..C&<>a`: a value left out below a range changes nothing
/// (corpus-pr3191:"QCG Quoted Filter Tests"/ValidateIgnoresAValueLeftOutBelowTheRange).
fn left_out_below(e: &FilterExpr) -> Permitted {
    use FilterExpr as F;
    let F::And(parts) = e else {
        return Permitted::Unmeasured;
    };
    match parts.as_slice() {
        [F::Range(Some(a), Some(c)), F::Ne(x @ (Value::Text(_) | Value::Code(_)))] if less(x, a) && less(a, c) => {
            Permitted::Value(a.clone())
        }
        _ => Permitted::Unmeasured,
    }
}

/// [`permitted`] of the shapes that need only an order of values.
fn permitted_in(e: &FilterExpr, order: &dyn Fn(&Value, &Value) -> Option<Ordering>) -> Permitted {
    use FilterExpr as F;
    match e {
        F::Eq(v) | F::Range(Some(v), _) | F::Ge(v) | F::Le(v) | F::Range(None, Some(v)) => Permitted::Value(v.clone()),
        F::Ne(_) | F::Gt(_) | F::Lt(_) | F::Like(..) | F::NotLike(..) => Permitted::Error,
        F::Or(parts) => match parts.as_slice() {
            // `B|<>X`, `<>X|B`.
            [F::Eq(v), F::Ne(x)] | [F::Ne(x), F::Eq(v)] if order(v, x).is_some_and(Ordering::is_ne) => Permitted::Error,
            _ => lowest_of_union(parts, order),
        },
        // `<>A&<>B` (corpus PR 2687), `A..C&<>B`, `A..C&<>A`, `<>A&A..C`.
        F::And(parts) => match parts.as_slice() {
            [F::Ne(_), F::Ne(_)] => Permitted::Error,
            [F::Range(Some(a), Some(b)), F::Ne(x)] | [F::Ne(x), F::Range(Some(a), Some(b))] => {
                match (order(a, x), order(x, b)) {
                    (Some(Ordering::Equal), Some(Ordering::Less)) => Permitted::Value(b.clone()),
                    (Some(Ordering::Less), Some(Ordering::Less)) => Permitted::Value(a.clone()),
                    _ => Permitted::Unmeasured,
                }
            }
            _ => Permitted::Unmeasured,
        },
        _ => Permitted::Unmeasured,
    }
}

/// The value for the shapes with `&` and with an open side that only a quoted literal was measured on: `A&B`, `>=A&<=C` and
/// `A|>B` on Code, Text and Integer, the others on Text alone.
fn permitted_quoted_only(e: &FilterExpr, on_text: bool) -> Permitted {
    use FilterExpr as F;
    let same = |a: &Value, b: &Value| bound_order(a, b) == Some(Ordering::Equal);
    let (F::And(parts) | F::Or(parts)) = e else {
        return Permitted::Unmeasured;
    };
    let [first, second] = parts.as_slice() else {
        return Permitted::Unmeasured;
    };
    let value = |v: &Value| Permitted::Value(v.clone());
    if matches!(e, F::And(_)) {
        return match (first, second) {
            (F::Eq(a), F::Eq(b)) if less(a, b) => Permitted::Error,
            (F::Eq(a), F::Eq(b)) if on_text && same(a, b) => value(a),
            (F::Ge(a), F::Le(c)) if less(a, c) => value(a),
            (F::Ge(c), F::Le(a)) if on_text && less(a, c) => Permitted::Error,
            (F::Le(c), F::Ge(a)) if on_text && less(a, c) => value(a),
            (F::Gt(a), F::Lt(c)) if on_text && less(a, c) => Permitted::Error,
            // `A..C&B..D`.
            (F::Range(Some(a), Some(c)), F::Range(Some(b), Some(d)))
                if on_text && less(a, b) && less(b, c) && less(c, d) =>
            {
                value(b)
            }
            _ => Permitted::Unmeasured,
        };
    }
    match (first, second) {
        (F::Eq(a), F::Gt(b)) if less(a, b) => value(a),
        (F::Gt(b), F::Eq(a)) if on_text && less(a, b) => value(a),
        (F::Lt(b), F::Eq(c)) if on_text && less(b, c) => value(c),
        // `A*|B`: a pattern raises, as it does alone.
        (F::Like(pattern, false), F::Eq(b)) if on_text => match pattern.strip_suffix('*') {
            Some(start) if !start.contains(['*', '?']) && less(&Value::Text(start.into()), b) => Permitted::Error,
            _ => Permitted::Unmeasured,
        },
        _ => Permitted::Unmeasured,
    }
}

fn less(a: &Value, b: &Value) -> bool {
    bound_order(a, b) == Some(Ordering::Less)
}

/// [`permitted`] of values, closed ranges and `..B` joined by `|`.
fn lowest_of_union(parts: &[FilterExpr], order: &dyn Fn(&Value, &Value) -> Option<Ordering>) -> Permitted {
    use FilterExpr as F;
    let less = |a: &Value, b: &Value| order(a, b) == Some(Ordering::Less);
    // (lower bound, upper bound)
    let mut bounded: Vec<(&Value, &Value)> = Vec::new();
    let mut open_below: Vec<&Value> = Vec::new();
    for part in parts {
        match part {
            F::Eq(v) => bounded.push((v, v)),
            F::Range(Some(a), Some(b)) => bounded.push((a, b)),
            F::Range(None, Some(b)) => open_below.push(b),
            _ => return Permitted::Unmeasured,
        }
    }
    match open_below.as_slice() {
        [] => bounded
            .into_iter()
            .map(|(a, _)| a)
            .reduce(|low, a| if less(a, low) { a } else { low })
            .map_or(Permitted::Unmeasured, |v| Permitted::Value(v.clone())),
        // `D..E|..C`: the other parts lie above; one that touches `..C` is not measured.
        [upper] if bounded.iter().all(|(a, _)| less(upper, a)) => Permitted::Value((*upper).clone()),
        _ => Permitted::Unmeasured,
    }
}
