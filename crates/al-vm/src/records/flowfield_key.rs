//! The rows of a record whose key starts with a FlowField whose value depends on the row ([`super::FLOWFIELD_KEY`]): ordered
//! by the FlowField's value, then by the rest of the key and the primary key, ascending. `SetAscending(FlowField, false)`
//! reverses the FlowField only (ties stay in primary key order), `Ascending(false)`, FindLast and `Next(-1)` walk the exact
//! reverse, and the row read carries the FlowField's value without CalcFields. Pinned by record/keys-sorting/
//! corpus:"LT Y43 SA FlowField Tests" (a sum with two `field()` conditions: Count, FindFirst, FindSet, FindLast and `Next(-1)`,
//! SetAscending, Ascending, GetAscending; corpus PR 966) and corpus:"LT P166 Key Flow Order"/TryLoop, corpus:"LT P166 Key Flow Order"/SetCurrentKey_FlowField_FindSetOrder, corpus:"LT P166 Key Flow Order"/SetCurrentKey_FlowField_Descending, corpus:"LT P166 Key Flow Order"/SetCurrentKey_FlowFieldThenPrimaryKey_FindSetOrder, corpus:"LT P166 Key Flow Order"/SetCurrentKey_PrimaryKeyOrderForComparison (a count with one
//! condition, `Ascending(false)`, `SetCurrentKey(Cnt, Id)`). An exist is pinned by corpus:"LT PW FlowField Key Rule"/FlowFieldKey_Statement_PerShape; a Decimal average, min
//! and max and a lookup of a Text or Decimal field by corpus:"FFM Ops Tests"/FlowFieldSort_SetCurrentKeyFlowField_RowOrder, corpus:"FFM Ops Tests"/FlowFieldSort_FlowFieldFirstThenStoredField_RowOrder. Other FlowField kinds, a
//! FlowField after another key field and a second FlowField in the key are refused.
//!
//! the rows of a record keyed on a row-dependent FlowField, sorted by its value. Entry
//! points: `runs`, `scan_flowfield_key`, `measured_lookup_key`, `write_on_lookup_key`.

use super::*;
use al_builtins::assumptions::{Assumption, assume};

/// The methods that run on a record marked with `why` ([`super::MEDIA_KEY`] or [`super::FLOWFIELD_KEY`]) besides the ones
/// that give it a key of its own again: those that do not depend on the key or the order of the rows, and on a FlowField
/// key the finds (`Find` with `-` or `+` only), the walk and the sort order (checked when the rows are read, [`Session::scan_flowfield_key`]).
pub(super) fn runs(method: RecordOp, why: &str, args: &[Value]) -> bool {
    let independent = matches!(
        method,
        RecordOp::CurrentKey
            | RecordOp::FieldNo
            | RecordOp::IsTemporary
            | RecordOp::TableName
            | RecordOp::TableCaption
            | RecordOp::Count
            | RecordOp::IsEmpty
            | RecordOp::SetRange
            | RecordOp::SetFilter
            | RecordOp::GetFilter
            | RecordOp::GetFilters
            | RecordOp::HasFilter
            | RecordOp::Init
    );
    independent
        || (why == FLOWFIELD_KEY
            && matches!(
                method,
                RecordOp::FindFirst
                    | RecordOp::FindLast
                    | RecordOp::FindSet
                    | RecordOp::Next
                    | RecordOp::Ascending
                    | RecordOp::SetAscending
                    | RecordOp::GetAscending
                    | RecordOp::GetView
                    | RecordOp::CalcFields
            )
            || why == FLOWFIELD_KEY
                && method == RecordOp::Find
                && matches!(args.first(), Some(Value::Text(w)) if w.as_str() == "-" || w.as_str() == "+"))
}

impl Session {
    /// `SetAutoCalcFields` on a record whose key holds a Lookup FlowField: the rows keep the order and the auto-calculated
    /// fields carry their values (corpus:"REC LkKey Tests"/SetCurrentKey_BooleanLookupFirst_FilterOnTheFlowField, a Boolean
    /// lookup first; other places and types, assumption `flowfield-lookup-key-order`). Under a key that starts with another
    /// FlowField kind (sum, count, ...) it is not pinned and refuses.
    pub(super) fn auto_calc_on_lookup_key(&self, method: RecordOp, rec: &Rec, why: &str) -> bool {
        if why != FLOWFIELD_KEY || method != RecordOp::SetAutoCalcFields {
            return false;
        }
        let Ok(t) = self.table(rec) else {
            return false;
        };
        let calc = self.calc_of(&t);
        let first_lookup = rec
            .borrow()
            .adhoc
            .as_ref()
            .and_then(|(_, wanted)| wanted.first())
            .and_then(|&p| calc(p))
            .is_some_and(|c| c.method == al_ir::CalcMethod::Lookup);
        if first_lookup {
            return true;
        }
        let measured = self.measured_lookup_key(rec, &t);
        if measured {
            assume(Assumption::FlowfieldLookupKeyOrder);
        }
        measured
    }

    /// The CalcFormula of the field at a position of `t`, `None` for a stored field.
    fn calc_of<'a>(&'a self, t: &TableDef) -> impl Fn(usize) -> Option<&'a al_ir::CalcFormula> + use<'a> {
        let schema = self.engine.program.objects[t.object as usize].table.as_ref();
        move |p| schema.and_then(|s| s.fields.get(p)).and_then(|f| f.calc.as_ref())
    }

    /// Whether the key of `rec` holds Lookup FlowFields of a measured type, and otherwise stored fields only, on a record
    /// that is not temporary: the keys whose rows `order_lookup_key` measures.
    pub(crate) fn measured_lookup_key(&self, rec: &Rec, t: &TableDef) -> bool {
        let r = rec.borrow();
        if r.temporary {
            return false;
        }
        let Some(fields) = t.keys.get(r.key) else {
            return false;
        };
        let calc = self.calc_of(t);
        fields.iter().any(|&p| calc(p).is_some())
            && fields.iter().all(|&p| match calc(p) {
                None => t.fields[p].stored,
                Some(c) => {
                    c.method == al_ir::CalcMethod::Lookup
                        && c.field.is_some_and(|at| {
                            self.engine.tables[c.table]
                                .as_ref()
                                .is_some_and(|s| s.fields[at].stored)
                        })
                        && matches!(
                            t.fields[p].ty,
                            RtType::Decimal
                                | RtType::Text(_)
                                | RtType::Code(_)
                                | RtType::Boolean
                                | RtType::Integer
                                | RtType::Date
                                | RtType::DateTime
                        )
                }
            })
    }

    /// The order main served before `flowfield-lookup-key-order`: one FlowField, first in the key, then stored fields; a
    /// sum, count or exist, a Decimal average, min or max, or a lookup of a Decimal, Text, Boolean, Integer or Date field.
    fn pinned_first_flowfield(&self, rec: &Rec, t: &TableDef, fields: &[usize]) -> bool {
        let calc = self.calc_of(t);
        let first = fields[0];
        // An average, a min and a max of a Decimal field, and a lookup of a Text or a Decimal field (negated or not),
        // order by their value like a sum: corpus:"FFM Ops Tests"/FlowFieldSort_SetCurrentKeyFlowField_RowOrder, corpus:"FFM Ops Tests"/FlowFieldSort_FlowFieldFirstThenStoredField_RowOrder (SetCurrentKey(FlowField)) and
        // corpus:"FFM Ops Tests"/FlowFieldSort_FlowFieldFirstThenStoredField_RowOrder (FlowField, then a stored field, with a filter on it, ascending and descending); al-runner issue
        // 7427. A lookup of a Boolean, an Integer or a Date field orders the same way, alone, before stored fields and
        // before the primary key field, with a filter on the stored fields and on the FlowField, a setup row missing
        // (the type's blank value) and after the looked-up rows changed (corpus:"REC LkKey Tests":
        // 205-213, corpus:"REC LkKey Tests"/SetCurrentKey_IntegerLookupFirst_RowOrder, corpus:"REC LkKey Tests"/SetCurrentKey_TextLookupFirst_RowOrder, corpus:"REC LkKey Tests"/SetCurrentKey_DateLookupFirst_RowOrder, corpus:"REC LkKey Tests"/KeyPrefixes_BooleanAndIntegerLookup_RowOrder, corpus:"REC LkKey Tests"/SetCurrentKey_BooleanLookupFirst_LoopRecordValues, corpus:"REC LkKey Tests"/SetCurrentKey_BooleanLookupFirst_FilterOnTheFlowField, corpus:"REC LkKey Tests"/SetCurrentKey_BooleanLookupFirst_AfterSetupChange).
        // Not these: a lookup of a FlowField is no key at all (SetCurrentKey answers false, record/keys-sorting/
        // corpus:"LT P166 Key Flow Order"/SetCurrentKey_ReturnValue_On_Unsortable_Fields_BQ, corpus:"LT P166 Key Flow Order"/BqTryTempStep `nestedFlowField`), and on a temporary record SetCurrentKey with a
        // lookup FlowField first does not take the key (`temporary_lookup_key`); both stay refused here.
        let plain_source = |c: &al_ir::CalcFormula| {
            !rec.borrow().temporary
                && c.field.is_some_and(|at| {
                    self.engine.tables[c.table]
                        .as_ref()
                        .is_some_and(|s| s.fields[at].stored)
                })
        };
        calc(first).is_some_and(|c| {
            use al_ir::CalcMethod as M;
            match c.method {
                M::Sum | M::Count | M::Exist => true,
                M::Average | M::Min | M::Max => plain_source(c) && t.fields[first].ty == RtType::Decimal,
                M::Lookup => {
                    plain_source(c)
                        && matches!(
                            t.fields[first].ty,
                            RtType::Decimal | RtType::Text(_) | RtType::Boolean | RtType::Integer | RtType::Date
                        )
                }
            }
        }) && fields[1..].iter().all(|&p| calc(p).is_none() && t.fields[p].stored)
    }

    /// The FlowFields a scan of `rec` calculates and orders by, empty when its key has none. Refused for a shape no test
    /// pins. A measured lookup key that the pinned corpus does not cover runs under `flowfield-lookup-key-order`.
    fn order_lookup_key(&self, rec: &Rec, t: &TableDef) -> Result<Vec<usize>, Signal> {
        let key = rec.borrow().key;
        let Some(fields) = t.keys.get(key) else {
            return Ok(Vec::new());
        };
        let calc = self.calc_of(t);
        let calcs: Vec<usize> = fields.iter().copied().filter(|&p| calc(p).is_some()).collect();
        let Some(&at) = calcs.first() else {
            return Ok(calcs);
        };
        if self.pinned_first_flowfield(rec, t, fields) {
            return Ok(calcs);
        }
        if self.measured_lookup_key(rec, t) {
            assume(Assumption::FlowfieldLookupKeyOrder);
            return Ok(calcs);
        }
        unsupported(format!(
            "the order of the rows by the FlowField {} of key {}: only a sum, count, exist, Decimal average, min or max first, then stored fields, or a lookup of a Text, Code, Decimal, Boolean, Integer, Date or DateTime field with stored fields, is pinned",
            t.fields[at].name,
            fields
                .iter()
                .map(|&p| t.fields[p].name.as_str())
                .collect::<Vec<_>>()
                .join(",")
        ))
    }

    /// The mark a `Copy` or a `RecordRef.GetTable` of `src` carries over when its key is a measured lookup key
    /// (assumption `flowfield-lookup-key-order`), `None` for any other record.
    pub(crate) fn lookup_key_copy_mark(&self, src: &Rec) -> Result<Option<&'static str>, Signal> {
        if src.borrow().unpinned_buffer != Some(FLOWFIELD_KEY) {
            return Ok(None);
        }
        let t = self.table(src)?;
        if !self.measured_lookup_key(src, &t) {
            return Ok(None);
        }
        assume(Assumption::FlowfieldLookupKeyOrder);
        Ok(Some(FLOWFIELD_KEY))
    }

    /// The values of the stored fields that the lookups in the key of `rec` read, in the stored row of its primary key.
    fn lookup_key_links(&mut self, rec: &Rec, t: &TableDef) -> Result<Vec<Value>, Signal> {
        let mut links: Vec<usize> = Vec::new();
        if let Some(fields) = t.keys.get(rec.borrow().key) {
            let calc = self.calc_of(t);
            for c in fields.iter().filter_map(|&p| calc(p)) {
                links.extend(c.conds.iter().filter_map(|k| match k.value {
                    al_ir::CalcValue::Field(p) | al_ir::CalcValue::UpperLimit(p) | al_ir::CalcValue::FieldFilter(p) => {
                        Some(p)
                    }
                    al_ir::CalcValue::Const(_) | al_ir::CalcValue::Filter(_) => None,
                }));
            }
        }
        let cx = self.cx_for(rec, t)?;
        let pk = Self::sql_key(rec, t, &rec.borrow().fields);
        let stored = self
            .store_for(rec)?
            .get(&cx, t, &pk)
            .map_err(|e| Signal::unsupported(format!("{e}")))?;
        Ok(stored.map_or_else(Vec::new, |row| links.iter().map(|&p| row[p].clone()).collect()))
    }

    /// `Validate` and `Modify` on a record with a measured lookup key, and `Copy` from such a record onto a record with a
    /// FlowField key, `None` for any other record or method. A `Modify`
    /// that changes a field the lookups read is refused: where the row then stands in the loop is not measured.
    pub(super) fn write_on_lookup_key(
        &mut self,
        method: RecordOp,
        rec: &Rec,
        why: &str,
        args: &mut [Value],
    ) -> Result<Option<Value>, Signal> {
        if why != FLOWFIELD_KEY || !matches!(method, RecordOp::Validate | RecordOp::Modify | RecordOp::Copy) {
            return Ok(None);
        }
        let t = self.table(rec)?;
        if method == RecordOp::Copy {
            // A Copy onto a record that has such a key already: the source decides.
            let Some(Value::Record(src)) = args.first() else {
                return Ok(None);
            };
            if self.lookup_key_copy_mark(src)?.is_none() {
                return Ok(None);
            }
        } else if !self.measured_lookup_key(rec, &t) {
            return Ok(None);
        }
        assume(Assumption::FlowfieldLookupKeyOrder);
        let modify = method == RecordOp::Modify;
        let before = if modify {
            self.lookup_key_links(rec, &t)?
        } else {
            Vec::new()
        };
        let flag = rec.borrow_mut().unpinned_buffer.take();
        let r = self.record_op_inner(method, rec, args);
        rec.borrow_mut().unpinned_buffer = flag;
        let r = r?;
        if modify {
            let after = self.lookup_key_links(rec, &t)?;
            if after.len() != before.len()
                || !before
                    .iter()
                    .zip(&after)
                    .all(|(a, b)| ops::compare(a, b).is_ok_and(|o| o.is_eq()))
            {
                return unsupported(
                    "a Modify that changes a field a lookup in the key reads: where the row then stands in the order of the lookup values is not pinned",
                );
            }
        }
        Ok(Some(r))
    }

    /// `SetCurrentKey` on a temporary record with a Lookup FlowField first: BC cannot sort by it. With the answer used it answers
    /// false and the key stays (corpus:"REC LkKey Tests"/SetCurrentKey_BooleanLookupFirst_TemporaryCopy, `SetCurrentKey` false, `CurrentKey` Id, the
    /// rows in primary key order); as a statement it raises "Sorting cannot be done" for the FlowField (corpus:"LT P166 Key Flow Order":
    /// 319, a lookup and the primary key field). `None` on any other record or key (a second FlowField in the key, another
    /// FlowField kind first): the scan decides those.
    pub(super) fn temporary_lookup_key(
        &self,
        rec: &Rec,
        t: &TableDef,
        wanted: &[usize],
    ) -> Result<Option<Value>, Signal> {
        if !rec.borrow().temporary {
            return Ok(None);
        }
        let calc = self.calc_of(t);
        let lookup_first = wanted
            .first()
            .and_then(|&p| calc(p))
            .is_some_and(|c| c.method == al_ir::CalcMethod::Lookup);
        if !lookup_first || wanted[1..].iter().any(|&p| calc(p).is_some()) {
            return Ok(None);
        }
        // Only these type, sign and use pairs are pinned: a Boolean lookup with the answer used (corpus:"REC LkKey Tests"/SetCurrentKey_BooleanLookupFirst_TemporaryCopy)
        // and a Text lookup as a statement (corpus:"LT P166 Key Flow Order"/SetCurrentKey_LookupFlowField_TemporaryRecord_BQ), neither negated.
        let negated = calc(wanted[0]).is_some_and(|c| c.negate);
        let pinned = !negated
            && match t.fields[wanted[0]].ty {
                RtType::Boolean => self.ret_used,
                RtType::Text(_) => !self.ret_used,
                _ => false,
            };
        if !pinned {
            return unsupported(format!(
                "SetCurrentKey on a temporary record with the Lookup FlowField {} first: only a Boolean lookup with the answer used and a Text lookup as a statement are pinned",
                t.fields[wanted[0]].name
            ));
        }
        if self.ret_used {
            return Ok(Some(Value::Boolean(false)));
        }
        Err(crate::transactions::al_error_code(
            &format!(
                "Sorting cannot be done based on the {} field(s) in the {} table.",
                t.fields[wanted[0]].name, t.name
            ),
            "DB:Ok",
        ))
    }

    /// [`Session::scan`] of a record whose key starts with a FlowField, `None` for any other key: every row of the filters,
    /// its FlowField calculated, sorted, then the first after `after` in the direction `forward`.
    pub(super) fn scan_flowfield_key(
        &mut self,
        rec: &Rec,
        t: &TableDef,
        forward: bool,
        after: &Option<Vec<Value>>,
    ) -> Result<Option<Option<Vec<Value>>>, Signal> {
        use std::cmp::Ordering;
        let ffs = self.order_lookup_key(rec, t)?;
        if ffs.is_empty() {
            return Ok(None);
        }
        let key = rec.borrow().key;
        let mut rows: Vec<(Vec<Value>, Vec<Value>)> = Vec::new();
        let mut cursor = None;
        while let Some(mut row) = self.scan_plain(rec, t, true, cursor.take())? {
            cursor = Some(position(t, key, &row));
            let probe = {
                let mut p = rec.borrow().clone();
                p.fields = row.clone().into();
                p.temporary = false;
                p.auto_calc.clear();
                Rc::new(RefCell::new(p))
            };
            let table = rec.borrow().table as usize;
            for &ff in &ffs {
                self.check_calc_field(table, ff)?;
                row[ff] = self.calc_value(&probe, ff)?;
            }
            rows.push((position(t, key, &row), row));
        }
        let mask = rec.borrow().field_descending;
        // A Code lookup value takes the order of a stored Code key (record/keys-sorting/KeyPunctuationOrder.al:194-251).
        // The measured lookup cells agree with that order and with plain text order, so values on which the two differ
        // are refused, as every Code lookup key was before.
        let code: Vec<bool> = t.keys.get(key).map_or_else(Vec::new, |fields| {
            fields
                .iter()
                .map(|&p| ffs.contains(&p) && matches!(t.fields[p].ty, RtType::Code(_)))
                .collect()
        });
        for (i, _) in code.iter().enumerate().filter(|(_, is_code)| **is_code) {
            let values = rows
                .iter()
                .map(|(p, _)| p)
                .chain(after.as_ref())
                .filter_map(|p| p.get(i));
            if !code_orders_agree(values.collect()) {
                return unsupported(format!(
                    "the order of the rows by the Code FlowField {}: its values sort differently as a Code key and as plain text, and which of the two orders a lookup FlowField takes is not pinned",
                    t.keys[key].get(i).map_or("", |&p| t.fields[p].name.as_str())
                ));
            }
        }
        let order = |a: &[Value], b: &[Value]| -> Ordering {
            for (i, (x, y)) in a.iter().zip(b).enumerate() {
                let o = if code.get(i) == Some(&true) {
                    ops::compare_key_value(x, y)
                } else {
                    ops::compare(x, y)
                }
                .unwrap_or(Ordering::Equal);
                let o = if i < 32 && mask & (1 << i) != 0 { o.reverse() } else { o };
                if o != Ordering::Equal {
                    return o;
                }
            }
            Ordering::Equal
        };
        rows.sort_by(|a, b| order(&a.0, &b.0));
        let hit = if forward {
            rows.into_iter()
                .find(|(p, _)| after.as_deref().is_none_or(|a| order(p, a) == Ordering::Greater))
        } else {
            rows.into_iter()
                .rev()
                .find(|(p, _)| after.as_deref().is_none_or(|a| order(p, a) == Ordering::Less))
        };
        Ok(Some(hit.map(|(_, row)| row)))
    }
}

/// Whether the order of a stored Code key and plain text order put `values` in the same order.
fn code_orders_agree(mut values: Vec<&Value>) -> bool {
    use std::cmp::Ordering;
    values.sort_by(|a, b| ops::compare_key_value(a, b).unwrap_or(Ordering::Equal));
    values
        .windows(2)
        .all(|w| ops::compare(w[0], w[1]).is_ok_and(|o| o != Ordering::Greater))
}
