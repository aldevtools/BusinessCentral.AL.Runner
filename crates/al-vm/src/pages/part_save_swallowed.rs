//! A save that the first call on a part tries fails, and BC swallows the error: the call answers as it would have and no
//! error reaches the test. Two saves are tried there: the insert of a new host (`swallow_part_prop_insert`) and the save of a
//! host's unsaved edit (`swallow_part_call_save`).
//!
//! The insert of a new host that the first `Visible()` or `Editable()` of a field-linked part tries (`new_host_on_part_access`)
//! fails. Pinned by pages/parts/PartLineBeforeHostKey.al R7031_* (codeunit 67582, pages 95604-95606; corpus PR 1134, in the
//! pin since c9aac994), the same on all three supported majors and for a part whose Visible is the constant true, a
//! variable set to false in OnNewRecord or a variable set to true in OnOpenPage:
//! - the page's OnInsertRecord runs, then the table's OnInsert; when either raises, no error reaches the test and Visible() and
//!   Editable() answer their normal values (:4032 R7031_ConstTrue_TableError_VisibleFirst `visible = Yes`, `visible_log =
//!   [P.OnInsertRecord: | H.OnInsert:]`; :4072 R7031_ConstTrue_PageError_VisibleFirst `visible_log = [P.OnInsertRecord:]`: the
//!   table's OnInsert does not run after OnInsertRecord raised);
//! - the host is not stored (`after_visible = 0 hosts, 1 lines`);
//! - nothing tries again: a second Visible() or Editable() and Close() run no insert trigger and the host stays unsaved
//!   (`editable_log = []`, `close_log = []`, `after_close = 0 hosts, 1 lines`; :4212 R7031_VarFalse_PageError_EditableFirst).
//!
//! Only a TestField error of triggers that wrote nothing to the database and changed no field of the record is measured
//! (whether BC rolls back a write made before the error is not pinned). Any other error, and any later call on the host or its
//! parts other than Close and Visible() or Editable() of a part, is refused. What GetLastErrorText reads after the swallowed
//! error is not pinned.
//!
//! For a part without a link the same holds at `Visible()` of the part for an `Error()` (code Dialog) raised in the body of
//! the host table's OnInsert, of the host page's OnInsertRecord or of an OnBeforeInsertEvent subscriber of the host table
//! (`new_host_part_access.rs` `insert_error_from_measured_hook`; corpus PR 2062
//! pages/parts/NewHostUnlinkedPartRoutes.al Error_{ListPlus,Card,Document}_PartVisible, PageError_*, SubscriberError_*:
//! `read` = `true`, 0 hosts, `close_log` = `[]`), and for an OnInsertRecord that answered false (Veto_*,
//! `new_host_part_access.rs`); there only Close is measured after it, and any call on the part is refused.
//!
//! The save of a host's edit at the first call on a part without a link (`unlinked_part_saves_host_edit.rs`) that fails on a
//! host table whose pin names the failure (`part_call_save_pins.rs`), after the steps the Fail_* cells take
//! (`failing_save_measured`), through assumption `unlinked-part-call-save-failure-swallowed` (corpus PR 2213,
//! pages/parts/NewHostTypedPartCallShapes.al, Fail_{ListPlus,Card,Document}_*; corpus PR 2142 NewHostTypedAfterPartRead.al
//! TypedFail_*), the same on each supported major: an `Error()` or `Error(ErrorInfo)` (code Dialog;
//! Fail_*_PartVisible_LastError, Fail_*_ErrorInfo), a TestField error (Fail_*_TestField_Open), a division by zero
//! (`AL:DivideByZero`, Fail_*_DivZero), FieldError (`NCLCSRTS:TableErrorStr`, Fail_*_FieldError) and a Get of a missing row
//! (`DB:RecordNotFound`, Fail_*_NotFound). The call answers `true`; GetLastErrorText and GetLastErrorCode read the error; the
//! stored row stays as it was; the page shows the record as before the save, so a field the trigger set before its error is
//! not shown (Fail_*_Changing `read_shown` = `/N1//0`); a row the trigger wrote before the error stays (Fail_*_Writing
//! `marks` = `1|1`).
//!
//! After any of them but TestField, Close runs nothing and stores nothing (`close_log` = `[]`). Each cell makes one later
//! call before its reads and Close, and nothing tries again (`again_log` = `[]`). Moves and part calls leave the page as it
//! was, so a chain of them is served while the host is still as the swallow left it (`host_as_swallowed`); a SetValue of the
//! typed control ends that state, and only reads and Close follow it.
//! After the plain `Error()` of "LT NTC Fail Host" (`SwallowedSave::PlainError`): a second Visible() or Editable() of the
//! part (Fail_*_PartVisibleTwice, Fail_*_ThenPartEditable), a SetValue of the control the test typed
//! (Fail_*_ThenTypedAgain), and the host's Next(), Previous() and Last(), which answer false, First(), which answers true,
//! and New(), none of which moves the page off the record it shows (`read_shown` = `/N1//0`; Fail_*_ThenNext,
//! Fail_*_ThenPrevious, Fail_*_ThenFirst, Fail_*_ThenLast, Fail_*_ThenNew; `host_move_after_swallowed_part_save`). After
//! the same error with an OnValidate on the typed field ("LT NTC Fail Validated Host", `SwallowedSave::ValidatedError`) a
//! SetValue of the typed control raises TestValidation, "This field cannot be validated since the key fields are not
//! valid.", with the Refresh hint on a Card and a Document host, and runs nothing (Fail_*_ThenTypedValidated). After the
//! other failures (`SwallowedSave::Other`) only reads of the host's fields and Close are measured.
//!
//! After a TestField error only reads of the host's fields are measured, and a Card left open does not close at the end of
//! the test, which passes (Fail_*_TestField_Open; `test_end.rs`). Close after it and a second call on the part are not:
//! corpus PR 2213 holds those cells (Held_Fail_*_TestField ended the BC session where the test runner isolates codeunits;
//! Held_Fail_*_TestField_ThenPartVisible failed with a TestField error no TryFunction caught). An Insert of an existing row
//! in the save (Held_Fail_*_Exists, an error BC defers) has no cell either (`unlinked_part_saves_host_edit.rs`). Any other
//! error code, any other call afterwards (`refuse_after_swallowed_part_save`) and Close after a TestField error are refused.

use super::*;
use al_builtins::native::AlError;
use al_builtins::page_op::PageMethod;

/// The field number of SystemId.
const SYSTEM_ID: u32 = 2_000_000_000;

impl Session {
    /// The insert that `m` (Visible or Editable of a part) tried on `host` failed with `e`. `writes` is the write mark and
    /// `fields` the host record's fields before the insert; `code`: the one error code measured for this part. `Ok(())`: the
    /// error is swallowed.
    pub(super) fn swallow_part_prop_insert(
        &mut self,
        host: &St,
        m: PageMethod,
        e: &AlError,
        writes: (i64, u64),
        fields: &[Value],
        code: &str,
    ) -> Result<(), Signal> {
        if e.code != code {
            return unsupported(format!(
                "an error other than {code} in the insert of a new host that {m} of its part tried (only {code} is pinned)"
            ));
        }
        if self.write_mark() != writes {
            return unsupported(format!(
                "a failed insert of a new host that {m} of its part tried, after its triggers wrote to the database (whether BC rolls the writes back is not pinned)"
            ));
        }
        let rec = self.page_rec(host);
        // The insert gives the record its SystemId before the triggers run; the other fields must be as before. The page's record
        // is put back as it was, without the SystemId (which SystemId it holds after the failed insert is not pinned; nothing
        // pinned after the swallow reads it).
        let table = self.table(&rec)?;
        let changed = rec.borrow().fields.iter().zip(fields).enumerate().any(|(i, (a, b))| {
            table.fields.get(i).is_none_or(|f| f.id != SYSTEM_ID)
                && !Self::same_values(std::slice::from_ref(a), std::slice::from_ref(b))
        });
        if changed || rec.borrow().fields.len() != fields.len() {
            return unsupported(format!(
                "a failed insert of a new host that {m} of its part tried, after its triggers changed the record (what the page shows then is not pinned)"
            ));
        }
        rec.borrow_mut().fields = fields.to_vec().into();
        let mut h = host.borrow_mut();
        h.dirty = false;
        h.part_insert_swallowed = true;
        drop(h);
        // What GetLastErrorText reads after the swallowed error is not pinned.
        self.last_error = al_builtins::native::unpinned_error();
        Ok(())
    }

    /// The save of `host`'s edit that the first call on a part without a link made failed with `e`, on a host table whose pin
    /// names the failure `kind` (`part_call_save_pins.rs`), after the test typed control `typed`; `before` holds the page
    /// record's fields before the save. The codes the cells of `kind` raise are swallowed: the page shows `before` again, `e`
    /// is the last error, and the host remembers the swallowed failure (`part_save_swallowed`; after a TestField error the
    /// edit stays unsaved). Any other code is refused.
    pub(super) fn swallow_part_call_save(
        &mut self,
        host: &St,
        e: AlError,
        before: &[Value],
        kind: SwallowedSave,
        typed: usize,
    ) -> Result<(), Signal> {
        let measured = match kind {
            SwallowedSave::PlainError | SwallowedSave::ValidatedError => e.code == "Dialog",
            SwallowedSave::TestField => e.code == "TestField",
            SwallowedSave::Other => {
                matches!(
                    e.code.as_str(),
                    "Dialog" | "AL:DivideByZero" | "NCLCSRTS:TableErrorStr" | "DB:RecordNotFound"
                )
            }
        };
        if !measured {
            return unsupported(format!(
                "an error with the code {} in the save of a host's edit that the first call on a part without a link made (not pinned)",
                e.code
            ));
        }
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::UnlinkedPartCallSaveFailureSwallowed);
        self.page_rec(host).borrow_mut().fields = before.to_vec().into();
        let writes = self.write_mark();
        {
            let mut h = host.borrow_mut();
            h.dirty = kind == SwallowedSave::TestField;
            h.part_save_swallowed = Some(PartSaveSwallowed {
                kind,
                typed,
                record: before.into(),
                writes,
                typed_since: false,
            });
        }
        self.last_error = e;
        Ok(())
    }

    /// TestPage.Close() of `st` after the swallowed save of a part call (`swallow_part_call_save`): it saves nothing (module
    /// header). After a TestField error it is refused: corpus PR 2213 holds that cell.
    pub(super) fn close_after_swallowed_part_save(&mut self, st: &St) -> Result<(), Signal> {
        match st.borrow().part_save_swallowed.as_ref().map(|p| p.kind) {
            None => return Ok(()),
            Some(SwallowedSave::TestField) => {
                return unsupported(
                    "TestPage.Close() after a TestField error that the save at the first call on a part without a link swallowed (not pinned)",
                );
            }
            Some(_) => {}
        }
        st.borrow_mut().dirty = false;
        Ok(())
    }

    /// The answer of the host's Next(), Previous(), First(), Last() or New() `m` on `st` after a swallowed plain `Error()`
    /// (`SwallowedSave::PlainError`): none moves the page or runs a trigger; Next, Previous and Last answer false, First true
    /// (module header). `None`: another call, or another state.
    pub(super) fn host_move_after_swallowed_part_save(&self, st: &St, m: PageMethod) -> Option<Value> {
        if st.borrow().host.is_some()
            || st.borrow().part_save_swallowed.as_ref().map(|p| p.kind) != Some(SwallowedSave::PlainError)
        {
            return None;
        }
        let answer = match m {
            PageMethod::Next | PageMethod::Previous | PageMethod::Last => Value::Boolean(false),
            PageMethod::First => Value::Boolean(true),
            PageMethod::New => Value::Null,
            _ => return None,
        };
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::UnlinkedPartCallSaveFailureSwallowed);
        Some(answer)
    }

    /// A call `m` on `st` (on `target` of it, or on the page itself) after the swallowed save of a part call of its host
    /// (`swallow_part_call_save`): only the calls corpus PR 2213 measures afterwards pass (module header). A field read of a
    /// host control, and Close, after any of them; and any chain of the calls the cells make one of, each of which runs nothing
    /// and moves nothing: after a plain `Error()`
    /// (`SwallowedSave::PlainError`) the moves of `host_move_after_swallowed_part_save`, a SetValue of the control the test
    /// typed (Fail_*_ThenTypedAgain), and Visible() or Editable() of the part; after the same error with an OnValidate on the
    /// typed field (`SwallowedSave::ValidatedError`) a SetValue of the typed control, which raises TestValidation
    /// (Fail_*_ThenTypedValidated). Review of runner PR 10823 (round 1, H2): a SetValue of any other control is refused.
    pub(super) fn refuse_after_swallowed_part_save(
        &self,
        st: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
    ) -> Result<(), Signal> {
        let host = st
            .borrow()
            .host
            .as_ref()
            .and_then(|(h, _)| h.upgrade())
            .unwrap_or_else(|| st.clone());
        let on_part = !Rc::ptr_eq(&host, st);
        let Some(swallowed) = host.borrow().part_save_swallowed.clone() else {
            return Ok(());
        };
        let PartSaveSwallowed { kind, typed, .. } = swallowed;
        let plain = kind == SwallowedSave::PlainError;
        let read = match (on_part, target) {
            (false, None) => m == PageMethod::Close,
            (false, Some(ControlTarget::Control(_))) => m == PageMethod::Value,
            _ => false,
        };
        if read {
            return Ok(());
        }
        let later = match (on_part, target) {
            (false, None) => {
                plain
                    && matches!(
                        m,
                        PageMethod::Next
                            | PageMethod::Previous
                            | PageMethod::First
                            | PageMethod::Last
                            | PageMethod::New
                    )
            }
            (false, Some(ControlTarget::Control(idx))) => {
                m == PageMethod::SetValue
                    && *idx == typed
                    && matches!(kind, SwallowedSave::PlainError | SwallowedSave::ValidatedError)
            }
            (true, None) => plain && matches!(m, PageMethod::Visible | PageMethod::Editable),
            (_, Some(_)) => false,
        };
        if !(later && self.host_as_swallowed(&host, &swallowed)) {
            return unsupported(format!(
                "TestPage.{m} on a host (or its part) whose save at the first call on a part without a link failed and was swallowed (not pinned)"
            ));
        }
        if let Some(p) = host.borrow_mut().part_save_swallowed.as_mut() {
            p.typed_since |= m == PageMethod::SetValue;
        }
        if kind == SwallowedSave::ValidatedError {
            // Fail_*_ThenTypedValidated: no hint on the ListPlus host, the hint on the Card and the Document host.
            let engine = self.engine();
            let name = page_of(&engine, &host).controls[typed].name.clone();
            let list_plus =
                engine.object_facts[host.borrow().object as usize].page_type == Some(ir::PageType::ListPlus);
            return Err(super::dirty_step::key_fields_not_valid(&name, !list_plus));
        }
        Ok(())
    }

    /// Whether `host` is still as the swallow left it, the state every later call of a Fail_* cell starts from: no SetValue
    /// since, the page record the restored one, the host table holding the one row, and no database write since (review of
    /// runner PR 10823).
    fn host_as_swallowed(&self, host: &St, s: &PartSaveSwallowed) -> bool {
        !s.typed_since
            && s.writes == self.write_mark()
            && Self::same_values(&self.page_rec(host).borrow().fields, &s.record)
            && self.source_table_holds(host, 1)
    }

    /// Control `idx` of `st` runs no validate trigger: none on the control, and its field has no OnValidate and no
    /// OnBeforeValidate or OnAfterValidate of a table extension.
    pub(super) fn control_runs_no_validate(&self, st: &St, idx: usize) -> bool {
        let engine = self.engine();
        page_of(&engine, st).controls[idx].trigger("onvalidate").is_none()
            && self.control_field(st, idx).is_some_and(|f| {
                f.on_validate.is_none() && f.ext_before_validate.is_empty() && f.ext_after_validate.is_empty()
            })
    }

    /// A call on `st` after the swallowed insert of its host (or of `st` itself): only Close of the host and Visible() or
    /// Editable() of a part are pinned. After a row New() started that a part access stored (`new_row_stored_by_part_access`,
    /// `new_host_part_access.rs`), only Close of the host is, and a read that cannot depend on the row: `static_caption`, the
    /// Caption of a control with no CaptionClass, whose source field has none either (it reads metadata alone). `name` is
    /// `None` for a control call.
    pub(super) fn refuse_after_part_insert(
        &self,
        st: &St,
        name: Option<PageMethod>,
        static_caption: bool,
    ) -> Result<(), Signal> {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let is_part = host.is_some();
        let (swallowed, new_row) = {
            let h = host.as_ref().map_or_else(|| st.borrow(), |h| h.borrow());
            (h.part_insert_swallowed, h.new_row_stored_by_part_access)
        };
        let call = || name.map_or_else(|| "a control call".to_string(), |n| n.to_string());
        if new_row && !(name == Some(PageMethod::Close) && !is_part) && !static_caption {
            return unsupported(format!(
                "{} on a row New() started (or its part) that the first call on a part without a link stored (only Close and a static Caption are pinned)",
                call()
            ));
        }
        if !swallowed {
            return Ok(());
        }
        let allowed = match name {
            Some(PageMethod::Visible | PageMethod::Editable) => is_part,
            Some(PageMethod::Close) => !is_part,
            _ => false,
        };
        if allowed {
            return Ok(());
        }
        unsupported(format!(
            "{} on a new host (or its part) whose insert, tried by Visible() or Editable() of a part, failed (only Close and the part's Visible() and Editable() are pinned)",
            call()
        ))
    }

    /// Whether `m` on control `c` reads a static caption: Caption() of a control with no CaptionClass, bound to nothing or to a
    /// field that declares no CaptionClass, literal or expression (`refuse_after_part_insert`).
    pub(super) fn static_caption_read(&self, c: &ControlRef, m: PageMethod) -> bool {
        let ControlTarget::Control(idx) = c.target else {
            return false;
        };
        if m != PageMethod::Caption {
            return false;
        }
        // The field's CaptionClass as the caption reader sees it (`control_caption_plain`): a literal one can raise
        // OnResolveCaptionClass too.
        let no_class = page_of(&self.engine(), &c.page).controls[idx]
            .prop("captionclass")
            .is_none();
        no_class
            && self.control_field(&c.page, idx).is_none_or(|f| {
                f.caption_class.is_none()
                    && f.caption_class_refusal.is_none()
                    && !f.properties.iter().any(|(k, _)| k.eq_ignore_ascii_case("captionclass"))
            })
    }
}
