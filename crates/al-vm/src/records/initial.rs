//! The field values of a fresh record (`Session::initial_fields`): each field's `InitValue` where declared, else its type's
//! default, worked out once per table and session (`InitialFields`; not for a table with an InitValue at the limit of a
//! Decimal, whose assumption each build marks), the state of a fresh record variable
//! (`Session::fresh_record`), and a record state built around given field values (`state_with_fields`).
//!
//! the field values of a fresh record (moved out of `records.rs`): each field's `InitValue` where
//! declared, else its type's default, worked out once per table and session (`InitialFields`,
//! `Session::initial_cache`; a shared object such as a Blob is built fresh for each record, and a
//! table without one hands out the cached values as a shared `Fields`), with the InitValue of a table
//! extension field of an app not installed yet cleared (corpus:"LT Y8 Install Order Tests"/Y8_LaterAppTableExtension_DuringEarlierInstall). Also
//! `state_with_fields`, a copy of a record's state around given field values. Entry points:
//! `Session::initial_fields`, `state_with_fields`, `unevaluable_init_value` (the two InitValue forms BC cannot evaluate).

use super::Rec;
use crate::Session;
use al_builtins::marks::Transfer;
use al_builtins::ops;
use al_builtins::record_fields::Fields;
use al_builtins::value::{RecordState, Value};
use std::rc::Rc;

impl Session {
    /// Field values of a fresh record: `InitValue` where declared, else the type default.
    pub(crate) fn initial_fields(&mut self, table: usize) -> Fields {
        // The values are the same for every record of the table, so they are worked out once per session and copied
        // (a text shares its buffer, copy on write). A value that is a shared object (a Blob's buffer) is built fresh
        // for each record in its slot of the copy (issue 6133: a local record variable of a table with a Blob field
        // built every field anew on each call). A table without such a slot hands out the cached values themselves,
        // copied on the record's first write (issue 8570, `Fields`).
        if let Some(template) = self.initial_cache.get(&table) {
            let mut fields = if template.fresh.is_empty() {
                Fields::shared(Rc::clone(&template.values))
            } else {
                let mut fields = template.values.to_vec();
                let fresh = Rc::clone(&template.fresh);
                let engine = self.engine.clone();
                if let Some(t) = engine.program.objects[table].table.as_ref() {
                    for &i in fresh.iter() {
                        fields[i] = self.initial_field(&t.fields[i]);
                    }
                }
                fields.into()
            };
            self.clear_uninstalled_init_values(table, &mut fields);
            return fields;
        }
        let engine = self.engine.clone();
        let Some(t) = engine.program.objects[table].table.as_ref() else {
            return Fields::default();
        };
        let fields: Vec<Value> = t.fields.iter().map(|f| self.initial_field(f)).collect();
        // An InitValue that is a Decimal literal at the limit is built for every record, so each test that builds one marks
        // its assumption (`ops::held_at_limit`, as `Session::constant_cached` does for a literal in code).
        if fields.iter().any(ops::held_at_limit) {
            let mut fields = fields.into();
            self.clear_uninstalled_init_values(table, &mut fields);
            return fields;
        }
        let fresh: Rc<[usize]> = fields
            .iter()
            .enumerate()
            .filter(|(_, v)| {
                !matches!(
                    v,
                    Value::Null
                        | Value::Boolean(_)
                        | Value::Integer(_)
                        | Value::BigInteger(_)
                        | Value::Decimal(_)
                        | Value::Byte(_)
                        | Value::Char(_)
                        | Value::Text(_)
                        | Value::Code(_)
                        | Value::Date(..)
                        | Value::Time(_)
                        | Value::DateTime(_)
                        | Value::Duration(_)
                        | Value::Guid(_)
                        | Value::DateFormula(_)
                        | Value::Option(..)
                        | Value::Enum(..)
                )
            })
            .map(|(i, _)| i)
            .collect();
        // The cache keeps no shared object of this record: its slots are built fresh on every copy, and a Blob buffer the
        // cache held would count as one more holder of this record's buffer (`temp_blob_share.rs`).
        let mut values = fields.clone();
        for &i in fresh.iter() {
            values[i] = Value::Null;
        }
        let values: Rc<[Value]> = values.into();
        let mut fields = if fresh.is_empty() {
            Fields::shared(Rc::clone(&values))
        } else {
            fields.into()
        };
        self.initial_cache.insert(table, InitialFields { values, fresh });
        self.clear_uninstalled_init_values(table, &mut fields);
        fields
    }

    /// The InitValue of a table extension field of an app not installed yet does not apply: the field holds its type's
    /// default (corpus:"LT Y8 Install Order Tests"/Y8_LaterAppTableExtension_DuringEarlierInstall, row 1 that XApp A's install writes has an empty
    /// "Y8 XB Mark", XApp B's InitValue 'B init' applies to B's own install row and at test time).
    /// It takes `&mut` to `fields` only for a slot it clears, so a shared buffer stays shared unless one is cleared.
    fn clear_uninstalled_init_values(&mut self, table: usize, fields: &mut Fields) {
        if self.events.not_installed_apps.as_ref().is_none_or(|a| a.is_empty()) {
            return;
        }
        let engine = self.engine.clone();
        let Some(t) = engine.program.objects[table].table.as_ref() else {
            return;
        };
        for (i, f) in t.fields.iter().enumerate() {
            if f.init.is_some()
                && let Some(d) = f.declared_in
                && d as usize != table
                && self.object_app_not_installed(d as usize)
                && let Some(slot) = fields.get_mut(i)
            {
                *slot = self.default_value(&f.ty);
            }
        }
    }

    /// The state of a fresh record variable of `table`; `temporary` as the variable's type has it, with the table's own
    /// `TableType = Temporary` already applied (`Session::default_value`).
    pub(crate) fn fresh_record(&mut self, table: u32, temporary: bool) -> RecordState {
        // The state is made without the table's definition, and a field of it can be set and read without it too.
        self.mark_record_of(table);
        let temp_id = temporary.then(|| self.new_temp_id());
        RecordState {
            table,
            temporary,
            temp_id,
            company: None,
            change_company_called: false,
            moved_to_session_company: false,
            crm: self.engine.object_facts[table as usize].crm(),
            crm_opened: Default::default(),
            fields: self.initial_fields(table as usize),
            filters: Default::default(),
            decimal_cut_filters: Vec::new(),
            filter_generation: Default::default(),
            filter_group: 0,
            marks: Vec::new(),
            marked_only: false,
            read_isolation: Default::default(),
            // A record in a test run is Validated (corpus record/TestSecurityFilteringContracts.al:161-175).
            security_filtering: 0,
            declared_security_filtering: 0,
            declared_security_filtering_unpinned: false,
            security_filtering_unpinned: false,
            security_filtering_array: false,
            key: 0,
            adhoc: None,
            ascending: true,
            field_descending: 0,
            position: None,
            auto_calc: Vec::new(),
            load: Default::default(),
            touched: false,
            assigned: false,
            inserted: false,
            holds_own_insert: false,
            row_id: None,
            free_read: None,
            fields_from_other: false,
            copied_in: false,
            array_element: false,
            dirty_base: None,
            is_dirty_base: al_builtins::value::DirtyBase::Fresh,
            last_modify: None,
            failed_insert: None,
            row_origin: None,
            version_entry: Default::default(),
            own_read: Default::default(),
            rolled_read: Default::default(),
            probed_source: Default::default(),
            by_value_ref_source: Default::default(),
            globals: Default::default(),
            unpinned_buffer: None,
            get_table_lookup_key: false,
            key_walk: Default::default(),
            uncreated_import: Default::default(),
            view_assumptions: Default::default(),
            buffer_assumption: None,
            innermost_xrec_assumed: false,
            failed_insert_id: false,
            auto_calc_dropped: false,
            flow_key_read: None,
            run_page_link: None,
            page_view: Default::default(),
            codeunit_read: Default::default(),
            row_source: Default::default(),
            request_page_source: false,
            value_marks: Default::default(),
            methods: Default::default(),
        }
    }

    /// The value of field `f` in a fresh record.
    fn initial_field(&mut self, f: &al_ir::Field) -> Value {
        match &f.init {
            Some(c) => ops::convert(crate::constant(c), &f.ty).unwrap_or_else(|_| self.default_value(&f.ty)),
            None => self.default_value(&f.ty),
        }
    }
}

/// The field values of a fresh record of one table (`Session::initial_fields`): the values to copy, and the positions of
/// those that are shared objects and are built fresh for each record instead.
pub(crate) struct InitialFields {
    /// Shared by every record of a table without fresh slots (`Fields::Shared`).
    values: Rc<[Value]>,
    fresh: Rc<[usize]>,
}

/// A copy of `rec`'s state with `fields` as its field values. Rec's own fields are left out of the copy instead of being
/// copied only to be replaced (issue 6133: NP Retail's tables are wide). The caller names the `transfer` (ADR-088).
pub(crate) fn state_with_fields(rec: &Rec, fields: Fields, transfer: Transfer) -> RecordState {
    let mut st = match rec.try_borrow_mut() {
        Ok(mut r) => {
            let own = std::mem::take(&mut r.fields);
            let st = r.transfer(transfer);
            r.fields = own;
            st
        }
        Err(_) => rec.borrow().transfer(transfer),
    };
    st.fields = fields;
    st
}

/// The record has the view a declared variable without attributes starts with (`Session::fresh_record`): filter group 0, no
/// marks, not MarkedOnly, the primary key ascending, the session company, no buffer refused as unpinned, no RunPageLink, the
/// default ReadIsolation, a full load, no auto-calculated fields and SecurityFiltering Validated, pinned.
pub(crate) fn declared_view(rec: &RecordState) -> bool {
    rec.filter_group == 0
        && rec.marks.is_empty()
        && !rec.marked_only
        && rec.key == 0
        && rec.adhoc.is_none()
        && rec.ascending
        && rec.field_descending == 0
        && rec.company.is_none()
        && rec.unpinned_buffer.is_none()
        && rec.run_page_link.is_none()
        && rec.read_isolation.assigned() == 0
        && rec.load.list.request().is_none()
        && !rec.load.partial
        && rec.auto_calc.is_empty()
        && rec.security_filtering == 0
        && rec.declared_security_filtering == 0
        && !rec.security_filtering_unpinned
        && !rec.declared_security_filtering_unpinned
}

/// The error BC raises when it evaluates the `InitValue` of `f`, for the two forms the corpus pins as
/// unevaluable (corpus:"Test DateTime InitValue"): `0DT` on a DateTime, and a closing-date
/// literal (`C20260101D`) on a Date. Every other form is `None`.
pub(crate) fn unevaluable_init_value(f: &al_ir::Field) -> Option<String> {
    use al_builtins::value::RtType;
    let text = f.init_text.as_deref()?.trim();
    if f.init.is_some() {
        return None;
    }
    match &f.ty {
        RtType::DateTime if text.eq_ignore_ascii_case("0DT") => {
            Some("The value \"01/01/0001 00:00:00\" can't be evaluated into type DateTime.".into())
        }
        RtType::Date => {
            let inner = text.strip_prefix(['C', 'c'])?.strip_suffix(['D', 'd'])?;
            (inner.len() == 8 && inner.chars().all(|c| c.is_ascii_digit()))
                .then(|| format!("The format of the Date '{text}' does not match your device's date settings."))
        }
        _ => None,
    }
}
