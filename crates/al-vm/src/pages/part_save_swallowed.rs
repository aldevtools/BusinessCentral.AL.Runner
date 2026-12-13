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
//! The save of a host's edit at the first call on a part without a link (`unlinked_part_saves_host_edit.rs`) that fails with
//! an `Error()` (code Dialog) or a TestField error, through assumption `unlinked-part-call-save-failure-swallowed` (corpus PR
//! 2213, pages/parts/NewHostTypedPartCallShapes.al, codeunit 59350 "LT NTC Tests", Fail_{ListPlus,Card,Document}_*; corpus PR
//! 2142 NewHostTypedAfterPartRead.al TypedFail_*): the call answers `true`; GetLastErrorText and GetLastErrorCode read the
//! error (`read_error|text` = `LT NTC OnModify failed`, `read_error|code` = `Dialog`; Fail_*_TestField its text and
//! `TestField`); the stored row stays as it was; the page shows the record as before the save, so a field the trigger set
//! before its error is not shown (Fail_*_Changing `read_shown` = `/N1//0`); a row the trigger wrote before the error stays
//! (Fail_*_Writing `marks` = `1|1`). After an Error() nothing tries again: a second Visible() or Editable() of the part and a
//! SetValue of a host field run nothing, and Close runs nothing and stores nothing, even after that SetValue
//! (Fail_*_PartVisibleTwice, Fail_*_ThenPartEditable, Fail_*_ThenTypedAgain: `again_log` = `[]`, `close_log` = `[]`). After a
//! TestField error Close runs the save again, whose TestField error does not reach the test either, and stores nothing
//! (Fail_*_TestField `close_log` = `[H.OnModify:/N1//0;]`, `close_rows` = `1|///0`; `close_after_swallowed_part_save`). Any
//! other error code, any other call afterwards (`refuse_after_swallowed_part_save`) and a save at that Close that ends
//! otherwise are refused.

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

    /// The save of `host`'s edit that the first call on a part without a link made failed with `e`; `before` holds the page
    /// record's fields before the save. An Error() (code Dialog) or a TestField error is swallowed (module header): the page
    /// shows `before` again, `e` is the last error, and the host remembers the swallow (`part_save_swallowed`), with its edit
    /// still to save after a TestField error. Any other code is refused.
    pub(super) fn swallow_part_call_save(&mut self, host: &St, e: AlError, before: &[Value]) -> Result<(), Signal> {
        let test_field = match e.code.as_str() {
            "Dialog" => false,
            "TestField" => true,
            code => {
                return unsupported(format!(
                    "an error with the code {code} in the save of a host's edit that the first call on a part without a link made (only Dialog and TestField are pinned)"
                ));
            }
        };
        al_builtins::assumptions::assume(al_builtins::assumptions::Assumption::UnlinkedPartCallSaveFailureSwallowed);
        self.page_rec(host).borrow_mut().fields = before.to_vec().into();
        {
            let mut h = host.borrow_mut();
            h.dirty = test_field;
            h.part_save_swallowed = Some(test_field);
        }
        self.last_error = e;
        Ok(())
    }

    /// TestPage.Close() of `st` after the swallowed save of a part call (`swallow_part_call_save`): after an Error() nothing is
    /// saved, after a TestField error the save runs again and its TestField error is swallowed too, the page showing its
    /// record as before (module header). The close then goes on with nothing left to save. A save at the Close that succeeds
    /// or fails otherwise is refused.
    pub(super) fn close_after_swallowed_part_save(&mut self, st: &St) -> Result<(), Signal> {
        let Some(test_field) = st.borrow().part_save_swallowed else {
            return Ok(());
        };
        if test_field {
            let before = self.page_rec(st).borrow().fields.clone();
            let used = self.ret_used;
            let r = self.save_row(st);
            self.ret_used = used;
            match r {
                Err(Signal::Error(e)) if e.code == "TestField" => self.page_rec(st).borrow_mut().fields = before,
                Ok(()) | Err(Signal::Error(_)) => {
                    return unsupported(
                        "a TestPage.Close() whose save, after a TestField error a part call swallowed, does not fail with TestField again (not pinned)",
                    );
                }
                Err(e) => return Err(e),
            }
        }
        st.borrow_mut().dirty = false;
        Ok(())
    }

    /// A call `m` on `st` (on `target` of it, or on the page itself) after the swallowed save of a part call of its host
    /// (`swallow_part_call_save`): only the calls corpus PR 2213 measures afterwards pass. On the host: Close, a field read
    /// of a control (`read_shown`) and, after an Error(), a SetValue of a control that runs no validate trigger
    /// (Fail_*_ThenTypedAgain); on the part, after an Error(): Visible() and Editable() of the part (Fail_*_PartVisibleTwice,
    /// Fail_*_ThenPartEditable).
    pub(super) fn refuse_after_swallowed_part_save(
        &self,
        st: &St,
        m: PageMethod,
        target: Option<&ControlTarget>,
    ) -> Result<(), Signal> {
        let host = st.borrow().host.as_ref().and_then(|(h, _)| h.upgrade());
        let Some(test_field) = host
            .as_ref()
            .map_or_else(|| st.borrow(), |h| h.borrow())
            .part_save_swallowed
        else {
            return Ok(());
        };
        let allowed = match (host.is_some(), target) {
            (false, None) => m == PageMethod::Close,
            (false, Some(ControlTarget::Control(idx))) => {
                m == PageMethod::Value
                    || (m == PageMethod::SetValue && !test_field && self.control_runs_no_validate(st, *idx))
            }
            (true, None) => !test_field && matches!(m, PageMethod::Visible | PageMethod::Editable),
            (_, Some(_)) => false,
        };
        if allowed {
            return Ok(());
        }
        unsupported(format!(
            "TestPage.{m} on a host (or its part) whose save at the first call on a part without a link failed and was swallowed (not pinned)"
        ))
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
