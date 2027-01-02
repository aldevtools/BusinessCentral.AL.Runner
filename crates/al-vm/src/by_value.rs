//! By-value copies of records and arrays (ADR-010): what a record or array passed by value, or handed to an event,
//! StartSession or a Variant, becomes, and the record copies of `:=` and CopyArray. Entry: `Session::record_by_value`.

use crate::{Session, ops, records};
use al_builtins::assumptions::{Assumption, assume};
use al_builtins::marks::Transfer;
use al_builtins::native::Signal;
use al_builtins::value::{RecordState, RtType, Value};
use std::{cell::RefCell, rc::Rc};

impl Session {
    /// [`RecordState::copy_as_new_variable`] of a record of this session.
    pub(crate) fn new_variable_copy(&self, rec: &RecordState, transfer: Transfer) -> RecordState {
        rec.copy_as_new_variable(transfer, self.blob_positions(rec.table as usize))
    }

    /// [`RecordState::copy_as_unmeasured_variable`] of a record of this session.
    pub(crate) fn unmeasured_variable_copy(&self, rec: &RecordState, transfer: Transfer) -> RecordState {
        rec.copy_as_unmeasured_variable(transfer, self.blob_positions(rec.table as usize))
    }

    /// The positions of the Blob fields of table object `table`.
    fn blob_positions(&self, table: usize) -> impl Iterator<Item = usize> + '_ {
        self.engine.table_facts[table].blob_fields.iter().map(|(pos, _)| *pos)
    }

    /// The copy a parameter declared `temporary` (or of a TableType = Temporary table) gets of a record handed by value: an
    /// empty table of its own, the current values, no filters, the primary key ascending, no marks (see `call_inner`).
    pub(crate) fn temporary_param_copy(&mut self, rc: &Rc<RefCell<RecordState>>) -> Value {
        let mut st = self.new_variable_copy(&rc.borrow(), Transfer::ByValueParam);
        records::primary_view(&mut st);
        records::default_read_isolation(&mut st);
        st.temporary = true;
        st.temp_id = Some(self.new_by_value_temp_id(rc));
        Value::Record(Rc::new(RefCell::new(st)))
    }

    /// A record passed by value is a copy (ADR-010), of an xRec of a running call with Rec's view now (`pull_xrec_view`). A
    /// temporary record's copy gets an independent, empty table of its own (corpus
    /// record/TestTempTableContracts.al:TempVar_PassedByValue_CallerNotAffected).
    pub(crate) fn record_by_value(&mut self, rc: &Rc<RefCell<RecordState>>, transfer: Transfer) -> Value {
        self.pull_xrec_view(rc);
        let mut st = self.new_variable_copy(&rc.borrow(), transfer);
        // The source of the row, but unmeasured for a copy of a page's Rec (`row_source_carried`).
        st.row_source = self.row_source_carried(rc);
        // The callee's getter does not answer UpdLock after the caller's FindSet(true) (`A_Validate_Proc_HelperCodeunit_FindSetForUpdateLoop`,
        // corpus PR 2060: `copy` iso=Default, `caller after` UpdLock).
        st.read_isolation.forget_find_for_update();
        if st.temporary {
            st.temp_id = Some(self.new_by_value_temp_id(rc));
        }
        // A by-value copy of a record with a key on a Media field answers the primary key as its key (corpus:"W4 Key Tests"/SetCurrentKey_NotStoredFields);
        // the rest stays refused (`records::MEDIA_KEY`).
        if st.unpinned_buffer == Some(crate::records::MEDIA_KEY) {
            st.key = 0;
            st.adhoc = None;
            st.field_descending = 0;
        }
        // A copy of Rec of a page an action opened through `RunPageLink` holds Rec's fields and not the link's filters
        // (testpage/TestActionRunPageLinkFilterGroup.al:292-369, `filters=` in OnOpenPage and OnAfterGetCurrRecord); what else it
        // answers is not pinned (`records::RUN_PAGE_LINK_COPY`). Filters Rec's own code added stay and refuse GetFilters.
        // In OnOpenPage the filters of the RunPageView and of the target's SourceTableView are not handed either
        // (`run_page_link_open/action_open.rs`).
        if let Some(link) = st.run_page_link.take() {
            if crate::records::same_filters(&st.filters, &link) {
                st.filters.clear();
            } else if self.action_open_rec_unchanged(rc) {
                st.filters.clear();
                // A read of the copy's view, `GetFilters` say, is then flagged (corpus PR 3140).
                st.view_assumptions
                    .insert(al_builtins::assumptions::Assumption::RunPageActionOpenReads);
            }
            if st
                .unpinned_buffer
                .is_none_or(|w| w == crate::records::RUN_PAGE_LINK_OPEN_FILLED)
            {
                st.unpinned_buffer = Some(if self.pages.run_page_link_opening > 0 {
                    crate::records::RUN_PAGE_LINK_OPEN_COPY
                } else {
                    crate::records::RUN_PAGE_LINK_COPY
                });
            }
        }
        let copy = Rc::new(RefCell::new(st));
        self.note_xrec_copy(rc, &copy);
        Value::Record(copy)
    }

    /// [`Session::record_by_value`] for a copy whose SecurityFiltering the corpus does not measure: an event argument, a
    /// record handed to StartSession, a Variant's record, an array element passed by value
    /// (`RecordState::security_filtering_unmeasured_copy`).
    pub(crate) fn record_by_value_unmeasured(&mut self, rc: &Rc<RefCell<RecordState>>, transfer: Transfer) -> Value {
        let v = self.record_by_value(rc, transfer);
        if let Value::Record(copy) = &v {
            copy.borrow_mut().security_filtering_unmeasured_copy(&rc.borrow());
            // An event argument, a Variant, an array element: no cell passes a page's row so.
            copy.borrow_mut().row_source = self.row_source_carried(rc);
        }
        v
    }

    pub(crate) fn returned_value(
        &mut self,
        value: Value,
        locals: &[Value],
        object: usize,
        r: &al_ir::Routine,
    ) -> Value {
        let value = Self::returned_record(&r.ret, value);
        let value = self.returned(value, locals, r);
        // An OutStream a procedure returns is a copy (`dotnet::unstamp_out_stream`).
        crate::dotnet::unstamp_out_stream(&value);
        self.stream_variables.handed_out(&value);
        self.returned_array(value, locals, object, r)
    }

    /// A record a procedure returns does not answer UpdLock after a `FindSet(true)`
    /// (corpus-pr2621:"LT FSU Read Isolation Tests"). Only a record with that note is copied; every other one is handed
    /// back as before.
    fn returned_record(ret: &Option<RtType>, value: Value) -> Value {
        match value {
            Value::Record(rc)
                if matches!(ret, Some(RtType::Record(..))) && rc.borrow().read_isolation.found_for_update() =>
            {
                let mut st = rc.borrow().transfer(Transfer::ReturnValue);
                st.read_isolation.forget_find_for_update();
                Value::Record(Rc::new(RefCell::new(st)))
            }
            other => {
                al_builtins::xml::note_handed(&other);
                other
            }
        }
    }

    /// The value a parameter of type `param` gets where `call_inner` has no other rule: a handle is the caller's own object.
    /// An OutStream handed by value is a copy (`dotnet::unstamp_out_stream`), and an XML name table or namespace manager
    /// notes the step (`xml::note_handed`). An InStream in a Variant is not followed any more (`stream_variables`).
    pub(crate) fn argument(&mut self, v: Value, param: &RtType, by_var: bool) -> Result<Value, Signal> {
        if matches!(param, RtType::Variant) {
            self.stream_variables.handed_out(&v);
        }
        if !by_var && matches!(v, Value::Library(al_builtins::library_kind::LibraryKind::OutStream, _)) {
            crate::dotnet::unstamp_out_stream(&v);
        }
        al_builtins::xml::note_handed(&v);
        ops::convert_plain(v, param)
    }

    /// The copy of `rc` a Variant takes: assigned to a Variant, or handed to a Variant parameter of a procedure or an
    /// event. It alone keeps what ReadIsolation answers after `FindSet(true)` (corpus-pr2621:"LT FSU Read Isolation Tests").
    pub(crate) fn record_into_variant(&mut self, rc: &Rc<RefCell<RecordState>>) -> Value {
        let v = self.record_by_value_unmeasured(rc, Transfer::VariantBox);
        if let Value::Record(copy) = &v {
            copy.borrow_mut().read_isolation = rc.borrow().read_isolation;
        }
        v
    }

    /// The record a Variant gets by value where the source is no assignment: a Variant parameter of an event, an element of an
    /// array of Variant passed by value or copied by CopyArray. A temporary record goes by the rule of `variant_copy.rs`.
    pub(crate) fn record_handed_on(&mut self, rc: &Rc<RefCell<RecordState>>) -> Value {
        if rc.borrow().temporary {
            self.out_of_variant(rc, true)
        } else {
            self.record_into_variant(rc)
        }
    }

    /// The by-value copy of `rc` for a parameter of type `param`: a Variant parameter's copy is one whose SecurityFiltering
    /// the corpus does not measure ([`Session::record_by_value_unmeasured`]).
    pub(crate) fn record_by_value_into(&mut self, rc: &Rc<RefCell<RecordState>>, param: &RtType) -> Value {
        if matches!(param, RtType::Variant) {
            let copy = self.record_handed_on(rc);
            crate::consistent_marks::page_view_into_variant(rc, &copy);
            copy
        } else {
            self.record_by_value(rc, Transfer::ByValueParam)
        }
    }

    /// An array passed by value is a copy: the callee's writes and Clear do not reach the caller
    /// (corpus:"W5 Clear Tests"/Clear_ArrayPassedByValue). The SecurityFiltering of an array declared with the attribute is
    /// not measured there (corpus:"LT SF Flow"/SF_ArrayAndTemporaryVariable reads its elements only directly).
    pub(crate) fn array_by_value(&mut self, a: &Rc<RefCell<Vec<Value>>>, ty: &RtType) -> Result<Value, Signal> {
        // An element of an array of a Json type is a new object on the same node; an array of Variant keeps the object
        // (al-builtins `json/var.rs`).
        let json = crate::json_vars::is_json_array(ty);
        let variants = matches!(ty, RtType::Array(_, item) if matches!(**item, RtType::Variant));
        let items = a
            .borrow()
            .iter()
            .map(|v| match v {
                Value::Record(rc) => {
                    let copy = if variants {
                        self.record_handed_on(rc)
                    } else {
                        self.record_by_value_unmeasured(rc, Transfer::ArrayElement)
                    };
                    if let (Value::Record(c), true) = (&copy, rc.borrow().security_filtering_array) {
                        c.borrow_mut().security_filtering_not_measured();
                    }
                    Ok(copy)
                }
                // The array a call returned may hold dead elements (`returned_array.rs`).
                other if json => {
                    crate::returned_array::alive(other.clone()).map(|v| al_builtins::json::array_element_copy(&v))
                }
                other => crate::returned_array::alive(other.clone()),
            })
            .collect::<Result<Vec<Value>, Signal>>()?;
        let copy = Rc::new(RefCell::new(items));
        if al_builtins::shared_elements::is_shared_array(ty) {
            al_builtins::shared_elements::note_copy(a, &copy);
        }
        let copy = Value::Array(copy);
        al_builtins::xml::note_handed(&copy);
        Ok(copy)
    }

    /// What `:=` between two record variables copies: the field values and the state of the row in the buffer. `dst` keeps its own
    /// filters, key, marks and temporary rows. Callers: `:=` and [`Session::copyarray_elements`].
    pub(crate) fn assign_record_fields(&mut self, dst: &records::Rec, src: &records::Rec) -> Result<(), Signal> {
        self.note_write_after_consistent(dst, crate::consistent_marks::BufferWrite::RecordAssign);
        // A source whose buffer is not pinned and must not be copied (records.rs `copy_refused_mark`).
        if let Some(why) = records::copy_refused_mark(src) {
            return Err(Signal::unsupported(format!("an assignment from a record: {why}")));
        }
        // A copied record holds copies of its Blobs (value semantics). The corpus
        // does not tell a copy from a shared Blob (corpus:"Probe Format Record"
        // only formats the copy): docs/probes-needed.md.
        let fields: Vec<Value> = src
            .borrow()
            .fields
            .iter()
            .map(|f| match f {
                Value::Blob(slot) => {
                    let b = slot.borrow();
                    let mut copy = al_builtins::stream::BlobRef::of(al_builtins::stream::BlobCell::new(
                        al_builtins::stream::BlobBuf {
                            bytes: b.bytes.clone(),
                            write_pos: 0,
                            // A copy shows the bytes (and a stream over it reads them, streams/
                            // corpus:"PA Stream Contracts"/RecordAssign_CopiesBlobBytes), but CalcFields
                            // fetches the Blob from the stored row again (corpus:"Probe Type Forms":
                            // FormatRecord_AssignmentCopiesBlobBytes, BC 27.5).
                            // A source whose content was not fetched (a Get without CalcFields) gives a copy that reads
                            // empty (corpus:"LT PnA Blob AssignRename"/Assign_Stored `copy-content-notloaded`).
                            loaded: b.loaded,
                            fetched: b.fetched,
                            refetch: true,
                            temp_row: b.temp_row,
                            saved_output: b.saved_output.clone(),
                            temp_read: b.temp_read,
                            uncompressed: b.uncompressed,
                            // An unsaved stream write comes over as unsaved: CalcFields keeps it on a stored row
                            // (`Session::load_blobs`, al-runner issue 7360).
                            written: b.written,
                            written_base: b.written_base.clone(),
                            replaced: b.replaced.clone(),
                            render_pending: b.render_pending.clone(),
                            replaced_longer: b.replaced_longer,
                            call_stack_text: b.call_stack_text,
                            inserted: b.inserted,
                            // The first write into a copy of an unloaded Blob takes its content's place (`UNLOADED_WRITE`).
                            db_row: false,
                            utf16_binary: b.utf16_binary,
                            // Every other field starts as a new buffer's (not persisted, no stream).
                            ..Default::default()
                        },
                    ));
                    // corpus-pr2467:"LT Y49 Blob Saves"/Blob_CopiedOrTemporaryAndSaved_EqualsUnreadAndLoadedRow.
                    copy.set_saved(slot.saved());
                    Value::Blob(copy)
                }
                other => other.clone(),
            })
            .collect();
        let load = src.borrow().load.clone();
        // `:=` copies what Record.IsDirty compares with (corpus:"LT AC Record Is Dirty"/AC_IsDirty_Lifecycle `copy_dirty`).
        let dirty_base = src.borrow().is_dirty_base.copy();
        // The row version comes over with the fields, and where it came from (record/crud/
        // corpus:"LT Y76 Stale Buffers" Y76_Part1_FindSet_Assign, `assign/*`).
        let row_origin = src.borrow().row_origin;
        let row_source = self.row_source_carried(src);
        let failed_insert_id = src.borrow().failed_insert_id;
        let entry = src
            .borrow()
            .version_entry
            .carried(al_builtins::value::VersionVia::Assigned);
        let mut d = dst.borrow_mut();
        let fields = crate::platform::assumed_value::copied(fields, &src.borrow(), &d);
        self.replace_record_fields(dst, &mut d, fields, records::WholeWriter::Assignment);
        Session::blobs_of_other_record(&d, &src.borrow().fields);
        d.row_origin = row_origin;
        // The row's source comes over with the row (`records/row_source.rs`).
        d.row_source = row_source;
        d.version_entry = entry;
        d.failed_insert_id = failed_insert_id;
        d.take_buffer_marks(&src.borrow(), al_builtins::marks::Transfer::Assign);
        d.own_read = Default::default();
        d.rolled_read = Default::default();
        d.flow_key_read = None;
        d.probed_source = crate::blob_transfer::assigned(&d, &src.borrow(), self.commits);
        d.buffer_assumption = None;
        Self::carry_past_end(&mut d, src.borrow().buffer_assumption.clone());
        d.innermost_xrec_assumed = false;
        d.is_dirty_base = dirty_base;
        // The copy holds what the source's buffer held, if that is known.
        d.load.buffer = load.buffer;
        d.load.partial = load.partial;
        d.load.write_mark = load.write_mark;
        Ok(())
    }

    /// The elements of a CopyArray destination `into`, whose cells the native has just filled with those of the source; `own` are
    /// the cells it held before. An element declared as a Record takes the row as `:=` does and stays the record it was; a
    /// Variant takes a copy of the record it now holds. Every other element is what the native put there: a codeunit is shared.
    pub(crate) fn copyarray_elements(
        &mut self,
        into: &Rc<RefCell<Vec<Value>>>,
        own: Vec<Value>,
        element: &RtType,
    ) -> Result<(), Signal> {
        if matches!(element, RtType::Interface(_)) {
            return crate::interfaces::stop_at_unset_element(into, own);
        }
        for (i, own) in own.into_iter().enumerate() {
            let copied = into.borrow()[i].clone();
            let Value::Record(src) = &copied else { continue };
            // A row copied onto itself changes nothing: the element is its own source.
            if matches!(&own, Value::Record(dst) if Rc::ptr_eq(dst, src)) {
                continue;
            }
            if matches!(element, RtType::Record(..) | RtType::Variant) {
                assume(Assumption::CopyArrayRecordElement);
            }
            let cell = match (&own, element) {
                (Value::Record(dst), RtType::Record(..)) => {
                    self.assign_record_fields(dst, src)?;
                    own
                }
                _ => self.record_by_value_into(src, element),
            };
            into.borrow_mut()[i] = cell;
        }
        Ok(())
    }
}
