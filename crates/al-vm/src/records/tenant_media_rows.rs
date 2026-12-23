//! Tenant Media rows that an AL `Insert(false)` stores in the record store, next to the rows the media store computes.
//! Pinned by corpus:"LT Y48 Tenant Media Rows"/Record_Insert_TenantMediaDescriptionOnly_ReadsBack (Record_Insert_TenantMediaDescriptionOnly_ReadsBack):
//! `Init`, an `ID` and a `Description`, `Insert(false)`, then `Get`, `TestField(Description)` and `Delete()` of that row.
//! The provider refuses a scan while such a row is there (`platform::Providers::tenant_media_scan`) and the store refuses
//! its Modify (`VirtualTables::modifies_stored_rows`); this module checks the Record calls that name one row, and owns the
//! predicate `is_stored_tenant_media_id` with which a Media or MediaSet field holding such an ID is refused
//! (`Session::release_media`, `MediaSet.Insert`).

use super::*;
use al_builtins::assumptions::{self, Assumption};
use al_ir::{ObjKind, PublisherRef};

impl Session {
    /// Whether `t` is the platform table Tenant Media.
    pub(crate) fn is_tenant_media(&self, t: &TableDef) -> bool {
        self.engine.program.objects.get(t.object as usize).and_then(|o| o.id) == Some(crate::permissions::TENANT_MEDIA)
    }

    /// Whether `t` is the platform table Tenant Media Set.
    fn is_tenant_media_set(&self, t: &TableDef) -> bool {
        self.engine.program.objects.get(t.object as usize).and_then(|o| o.id)
            == Some(crate::permissions::TENANT_MEDIA_SET)
    }

    /// `RecordRef.Get(RecordId)` of Tenant Media while a row an AL Insert stored is there: the case reads that row with a
    /// Record `Get` (corpus:"LT Y48 Tenant Media Rows"/Record_Insert_TenantMediaDescriptionOnly_ReadsBack) only. Every other table and a temporary record keep their path.
    pub(crate) fn tenant_media_recordref_get_check(&self, t: &TableDef, rec: &Rec) -> Result<(), Signal> {
        if !rec.borrow().temporary && self.is_tenant_media(t) && self.tenant_media_has_stored_rows(t, rec)? {
            return tenant_media_read_refusal();
        }
        Ok(())
    }

    /// Whether the store holds a Tenant Media row an AL Insert stored.
    fn tenant_media_has_stored_rows(&self, t: &TableDef, rec: &Rec) -> Result<bool, Signal> {
        let cx = self.cx_for(rec, t)?;
        Ok(!self.store.stored_rows(&cx, t).is_empty())
    }

    fn null_media_key(key: &[Value]) -> bool {
        matches!(key, [Value::Guid(id)] if *id == [0; 16])
    }

    /// Whether the key of `rec` names a row an AL Insert stored, not one the media store computes.
    pub(super) fn tenant_media_stored_key(&self, t: &TableDef, rec: &Rec) -> Result<bool, Signal> {
        let cx = self.cx_for(rec, t)?;
        let key = t.primary_key(&rec.borrow().fields);
        Ok(self
            .store
            .stored_rows(&cx, t)
            .iter()
            .any(|row| super::stale_rule::same_key(&t.primary_key(row), &key)))
    }

    /// Whether `id` is the ID of a Tenant Media row an AL Insert stored. The media store does not hold such a row, so what a
    /// Media or MediaSet field that holds its ID does with it is not pinned (corpus:"LT Y48 Tenant Media Rows"/Record_Insert_TenantMediaDescriptionOnly_ReadsBack sets no field).
    pub(crate) fn is_stored_tenant_media_id(&self, id: [u8; 16]) -> bool {
        let Some(t) = self.table_def(crate::permissions::TENANT_MEDIA) else {
            return false;
        };
        let Some(&key) = t.keys.first().and_then(|k| k.first()) else {
            return false;
        };
        self.store
            .stored_rows(&self.cx, &t)
            .iter()
            .any(|row| matches!(row.get(key), Some(Value::Guid(g)) if *g == id))
    }

    /// The Record calls on a stored Tenant Media row: an Insert is the measured one or refused; a Delete of a stored row is
    /// the measured `Delete()` or refused; CalcFields serves only the empty Content read below and refuses every other
    /// CalcFields shape on a stored row. While such a row is there, a Find is refused (a
    /// RecordRef Get: `tenant_media_recordref_get_check`). The case makes both writes through a Record
    /// variable in their statement form: through a RecordRef or with the return value used they are refused. Every other
    /// table and a temporary record keep their path.
    pub(super) fn tenant_media_row_check(
        &mut self,
        t: &TableDef,
        rec: &Rec,
        method: RecordOp,
        args: &[Value],
    ) -> Result<(), Signal> {
        if rec.borrow().temporary {
            return Ok(());
        }
        if self.is_tenant_media_set(t) {
            return tenant_media_set_write_check(method);
        }
        if !self.is_tenant_media(t) {
            return Ok(());
        }
        match method {
            RecordOp::Insert => self.tenant_media_insert_check(t, rec, args),
            RecordOp::Delete if self.tenant_media_stored_key(t, rec)? => self.tenant_media_delete_check(t, args),
            RecordOp::CalcFields if self.tenant_media_stored_key(t, rec)? => {
                if !self.empty_media_content(t, &rec.borrow(), args) {
                    return unsupported("CalcFields of a Tenant Media row an AL Insert stored (not pinned)");
                }
                // Corpus PR 2343, record/crud/TestTenantMediaZeroGuid.al, automatic reader after the manual insert.
                assumptions::assume(Assumption::TenantMediaEmptyContent);
                Ok(())
            }
            // The case reads the stored row with a Record `Get` (:646) only.
            RecordOp::Find if self.tenant_media_has_stored_rows(t, rec)? => tenant_media_read_refusal(),
            _ => Ok(()),
        }
    }

    /// Statement Insert(false), a fresh key (including the null GUID), a nonempty Description
    /// and otherwise default fields. The table must have no insert subscribers or global insert trigger.
    /// See corpus:"LT Y48 Tenant Media Rows"/Record_Insert_TenantMediaDescriptionOnly_ReadsBack
    /// and corpus:"REC TenantMediaZeroGu Tests"/DirectTenantMediaInsertKeepsExplicitZeroGuid.
    fn tenant_media_insert_check(&mut self, t: &TableDef, rec: &Rec, args: &[Value]) -> Result<(), Signal> {
        let measured_call = args.len() == 1
            && !self.through_recordref
            && !self.ret_used
            && !arg_bool(args, 0)?
            && !self.listened(t, "onbeforeinsertevent", None)?
            && !self.listened(t, "onafterinsertevent", None)?
            && !self.global_enabled(t, GlobalOp::Insert)?;
        if !measured_call {
            return unsupported("an Insert into Tenant Media other than the measured Insert(false) (not pinned)");
        }
        let mut null_id = false;
        let measured_row = {
            let record = rec.borrow();
            t.fields
                .iter()
                .zip(&record.fields)
                .all(|(field, value)| match (field.id, value) {
                    (1, Value::Guid(_)) => {
                        null_id = Self::null_media_key(std::slice::from_ref(value));
                        // Keep main's non-null rule intact. The extra state checks bound only
                        // the newly admitted null-key writes and are not measured for other IDs.
                        !null_id || self.fresh_null_media_row(&record)
                    }
                    (2, Value::Text(text)) => !text.is_empty(),
                    (3, Value::Blob(blob)) => {
                        let content = blob.borrow();
                        content.bytes.is_empty() && content.render_pending.is_none()
                    }
                    // The system fields are the platform's (SystemId is given at the insert).
                    (id, _) if id >= 2_000_000_000 => true,
                    (_, value) => ops::compare(value, &Value::default_for(&field.ty)).is_ok_and(|order| order.is_eq()),
                })
        };
        if !measured_row {
            return unsupported(
                "an Insert into Tenant Media outside the fresh-key, description-only shape (not pinned)",
            );
        }
        let cx = self.cx_for(rec, t)?;
        let key = t.primary_key(&rec.borrow().fields);
        let exists = self
            .store
            .get(&cx, t, &key)
            .map_err(|e| Signal::unsupported(format!("{e}")))?
            .is_some();
        if exists {
            return unsupported("an Insert into Tenant Media of an ID that has a row (not pinned)");
        }
        // TestTenantMediaZeroGuid.al:11-26 covers one direct write. At this point the
        // GUID does not tell us its source or the transaction that produced it. Flag
        // every accepted null-key write until the controls in corpus PR 2343 are pinned.
        if null_id {
            assumptions::assume(Assumption::TenantMediaEmptyId);
        }
        Ok(())
    }

    /// Corpus PR 2343, TestTenantMediaZeroGuid.al: the manual and direct writers both feed an automatic reader.
    /// The table event subscriber got the row by the null key. Content is still an empty Blob.
    /// Keep the normal CalcFields path so all its read checks still apply.
    fn empty_media_content(&self, t: &TableDef, record: &RecordState, args: &[Value]) -> bool {
        let [Value::Integer(pos)] = args else {
            return false;
        };
        let pos = *pos as usize;
        !self.through_recordref
            && !self.ret_used
            && t.fields.get(pos).is_some_and(|field| field.id == 3)
            && Self::null_media_key(&t.primary_key(&record.fields))
            && record.position.as_deref().is_some_and(Self::null_media_key)
            && matches!(record.fields.get(pos), Some(Value::Blob(blob)) if {
                let content = blob.borrow();
                content.bytes.is_empty() && content.render_pending.is_none()
            })
            && self.empty_media_reader(record)
    }

    fn fresh_null_media_row(&self, record: &RecordState) -> bool {
        !record.inserted && !record.change_company_called && record.filters.is_empty() && !self.used_try_write_applies()
    }

    fn empty_media_reader(&self, record: &RecordState) -> bool {
        if !self.fresh_null_media_row(record) {
            return false;
        }
        let (Some(&object), Some(call)) = (self.frames.last(), self.call_stack.last()) else {
            return false;
        };
        let owner = &self.engine.program.objects[object];
        !self.of_microsoft_app(owner.app)
            && !self.is_bound_object(object)
            && owner.routines[call.routine].attributes.iter().any(|a| {
                let PublisherRef::Only(publisher) = &a.publisher else {
                    return false;
                };
                self.engine.program.objects[*publisher as usize].kind == ObjKind::Table
                    && a.name.eq_ignore_ascii_case("EventSubscriber")
            })
    }

    /// `Delete()` without an argument (corpus:"LT Y48 Tenant Media Rows"/Record_Insert_TenantMediaDescriptionOnly_ReadsBack), a Record statement, and no delete subscriber or global delete trigger.
    fn tenant_media_delete_check(&mut self, t: &TableDef, args: &[Value]) -> Result<(), Signal> {
        if args.is_empty()
            && !self.through_recordref
            && !self.ret_used
            && !self.listened(t, "onbeforedeleteevent", None)?
            && !self.listened(t, "onafterdeleteevent", None)?
            && !self.global_enabled(t, GlobalOp::Delete)?
        {
            return Ok(());
        }
        unsupported("a Delete of a Tenant Media row an AL Insert stored other than the measured Delete() (not pinned)")
    }
}

fn tenant_media_read_refusal() -> Result<(), Signal> {
    unsupported("a Find or a RecordRef Get of Tenant Media while a row an AL Insert stored is there (not pinned)")
}

/// A write to Tenant Media Set is refused, filtered or not: only the read of one unused set ID is measured (corpus PR 2085
/// TenantMediaInsertAndSetReads.al:740 TMS_UnusedId_Reads; assumption `media-text-guid-and-tenant-media`). The filtered
/// DeleteAll of a new ID would otherwise find no row and pass without a measurement.
fn tenant_media_set_write_check(method: RecordOp) -> Result<(), Signal> {
    match method {
        RecordOp::Insert
        | RecordOp::Modify
        | RecordOp::ModifyAll
        | RecordOp::Delete
        | RecordOp::DeleteAll
        | RecordOp::Rename => unsupported("a write to Tenant Media Set (only a read of an unused set ID is measured)"),
        _ => Ok(()),
    }
}
